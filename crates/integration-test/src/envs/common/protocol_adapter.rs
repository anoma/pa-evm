use alloy::node_bindings::AnvilInstance;
use alloy::primitives::utils::parse_ether;
use alloy::primitives::{Address, B256};
use alloy::providers::ext::AnvilApi;
use alloy::providers::{DynProvider, Provider, ProviderBuilder};
use anoma_pa_evm_bindings::generated::protocol_adapter::{
    IProtocolAdapter, ProtocolAdapter as PaContract,
};
use anoma_pa_testkit::environment::ProtocolAdapter as CoreProtocolAdapter;
use anoma_pa_testkit::environment::Transaction as CoreTransaction;
use anoma_pa_testkit::transaction::Transaction;
use anoma_rm_risc0::transaction::Transaction as ArmTxn;
use anyhow::Context;
use risc0_zkvm::Digest;

use super::commitment_tree::CommitmentTree;

pub struct ProtocolAdapter {
    pub pa: PaContract::ProtocolAdapterInstance<DynProvider>,
    /// The adapter through a provider without a wallet: the anvil node signs
    /// for `allowed_caller`.
    pub pa_as_allowed_caller: PaContract::ProtocolAdapterInstance<DynProvider>,
    /// The account that executes the transactions: the first of the two
    /// allowed callers of the adapter.
    pub allowed_caller: Address,
    pub commitment_tree: CommitmentTree,
}

impl ProtocolAdapter {
    /// Wraps the adapter, with the commitment tree it holds. The anvil node
    /// sends the `execute` calls for the first allowed caller of the adapter.
    pub(in crate::envs) async fn new(
        pa: PaContract::ProtocolAdapterInstance<DynProvider>,
        anvil: &AnvilInstance,
    ) -> anyhow::Result<Self> {
        let commitment_tree = CommitmentTree::read(&pa)
            .await
            .context("failed to read the commitment tree")?;

        let allowed_caller = pa
            .ALLOWED_CALLER_1()
            .call()
            .await
            .context("failed to read the first allowed caller")?;

        // A provider without a wallet, so that the node signs for the allowed caller.
        let node = ProviderBuilder::new()
            .connect_http(anvil.endpoint_url())
            .erased();
        node.anvil_impersonate_account(allowed_caller).await?;
        node.anvil_set_balance(
            allowed_caller,
            parse_ether("100").context("failed to parse the allowed caller balance")?,
        )
        .await?;
        let pa_as_allowed_caller = PaContract::ProtocolAdapterInstance::new(*pa.address(), node);

        Ok(Self {
            pa,
            pa_as_allowed_caller,
            allowed_caller,
            commitment_tree,
        })
    }

    async fn assert_root_consistency(&self, tx: &ArmTxn) -> anyhow::Result<()> {
        let pa_root = self.commitment_tree.ensure_latest_root(&self.pa).await?;

        let aggregation = tx
            .aggregation
            .as_ref()
            .context("the transaction must be aggregated")?;

        for (action_idx, action) in aggregation.instance.actions.iter().enumerate() {
            for (resource_idx, resource) in action.resource_instances.iter().enumerate() {
                let Some(commitment_tree_root) = resource.commitment_tree_root() else {
                    continue;
                };
                let consumed_root = B256::from_slice(commitment_tree_root.as_bytes());
                let is_historical = self
                    .pa
                    .isCommitmentTreeRootHistorical(consumed_root)
                    .call()
                    .await
                    .with_context(|| {
                        format!(
                            "failed to check the root of action {action_idx} resource {resource_idx}"
                        )
                    })?;

                anyhow::ensure!(
                    is_historical,
                    "the commitment tree root of action {action_idx} resource {resource_idx} \
                     is not a historical root of the PA: root={consumed_root:?}, \
                     pa_latest={pa_root:?}"
                );
            }
        }

        Ok(())
    }
}

impl CoreProtocolAdapter for ProtocolAdapter {
    type Transaction = Transaction;
    type CommitmentTree = CommitmentTree;

    async fn execute(&mut self, transaction: Self::Transaction) -> anyhow::Result<()> {
        let created_commitments: Vec<Digest> = transaction.created_commitments()?.collect();
        let tx = transaction.into_arm();

        self.assert_root_consistency(&tx).await?;

        let pa_tx: IProtocolAdapter::Transaction = tx.into();

        super::execute::execute_on_pa(&self.pa_as_allowed_caller, self.allowed_caller, pa_tx)
            .await?;

        self.commitment_tree.add(created_commitments);

        Ok(())
    }

    fn commitment_tree(&self) -> &Self::CommitmentTree {
        &self.commitment_tree
    }
}
