// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ERC1967Proxy} from "@openzeppelin-contracts-5.7.0/proxy/ERC1967/ERC1967Proxy.sol";
import {IProtocolAdapter as IProtocolAdapter_v2_0_1} from "anoma-pa-evm-2.0.1/src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter as ProtocolAdapter_v2_0_1} from "anoma-pa-evm-2.0.1/src/ProtocolAdapter.sol";
import {TxGen as TxGen_v2_0_1} from "anoma-pa-evm-2.0.1/test/libs/TxGen.sol";
import {DeployRiscZeroContractsMock} from "anoma-risc0-deployments-3.0.0/test/script/DeployRiscZeroContractsMock.s.sol";
import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {
    RiscZeroMockVerifier as RiscZeroMockVerifier_v3_1_0
} from "risc0-risc0-ethereum-3.1.0/contracts/src/test/RiscZeroMockVerifier.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.2.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.2.0/contracts/src/test/RiscZeroMockVerifier.sol";

import {ILogicRefDenylist} from "../src/interfaces/ILogicRefDenylist.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";

/// @notice Upgrades a proxy from the deployed implementation, taken from the published `anoma-pa-evm` package, to the
/// implementation of this source.
/// @dev Both sources are named `ProtocolAdapter.sol`. So forge writes the artifact of this source to
/// `out/ProtocolAdapter.sol/` and the artifact of the package to `out/src/ProtocolAdapter.sol/`. For a bare
/// `ProtocolAdapter.sol`, `vm.getCode` finds both artifacts and reverts. `setUp` checks the source of both artifacts.
/// The transaction for the deployed implementation comes from the generator of the package, which signs the delta
/// proof of that version.
contract ProtocolAdapterDeployedUpgradeTest is Test {
    using TxGen_v2_0_1 for Vm;

    /// @notice The artifact of this source.
    string internal constant _SOURCE_IMPLEMENTATION = "out/ProtocolAdapter.sol/ProtocolAdapter.json";

    /// @notice The artifact of the package. Only `setUp` reads this path. The plugin keeps only the last folder of an
    /// artifact path, and `ProtocolAdapter.sol` selects the artifact of this source.
    string internal constant _V2_0_1_IMPLEMENTATION_ARTIFACT = "out/src/ProtocolAdapter.sol/ProtocolAdapter.json";

    /// @notice The name of the package's artifact for the plugin, which reads `<file>:<contract>` as
    /// `out/<file>/<contract>.json`. The source path `dependencies/anoma-pa-evm-2.0.1/src/ProtocolAdapter.sol` names no
    /// artifact: the plugin then searches by contract name, finds two artifacts and reverts.
    string internal constant _V2_0_1_IMPLEMENTATION = "src/ProtocolAdapter.sol:ProtocolAdapter";

    address internal constant _OWNER = address(uint160(1));
    bytes32 internal constant _DENIED_LOGIC_REF = keccak256("DENIED_LOGIC_REF");
    bytes32 internal constant _KIND_TREE_ROOT = keccak256("KIND_TREE_ROOT");

    RiscZeroVerifierRouter internal _router;
    RiscZeroMockVerifier internal _mockVerifier;
    ProtocolAdapter internal _pa;
    address internal _allowedCaller1;
    address internal _allowedCaller2;

    function setUp() public {
        assertEq(
            _artifactSourcePath(_SOURCE_IMPLEMENTATION),
            "src/ProtocolAdapter.sol",
            "the source implementation artifact should come from this source"
        );
        assertEq(
            _artifactSourcePath(_V2_0_1_IMPLEMENTATION_ARTIFACT),
            "dependencies/anoma-pa-evm-2.0.1/src/ProtocolAdapter.sol",
            "the 2.0.1 implementation artifact should come from the package"
        );

        (_router,, _mockVerifier) = new DeployRiscZeroContractsMock().run();

        _allowedCaller1 = makeAddr("first allowed caller");
        _allowedCaller2 = makeAddr("second allowed caller");
        ProtocolAdapter_v2_0_1 deployedImplementation = new ProtocolAdapter_v2_0_1({
            riscZeroVerifierRouter: address(_router),
            riscZeroVerifierSelector: _mockVerifier.SELECTOR(),
            allowedCaller1: _allowedCaller1,
            allowedCaller2: _allowedCaller2
        });
        _pa = ProtocolAdapter(
            address(
                new ERC1967Proxy(
                    address(deployedImplementation), abi.encodeCall(ProtocolAdapter_v2_0_1.initialize, (_OWNER))
                )
            )
        );
    }

    function test_upgrade_from_the_deployed_implementation_keeps_the_storage_layout_and_the_state() public {
        // The generator of the package takes the mock verifier type of risc0-ethereum 3.1.0, which has the same ABI.
        (IProtocolAdapter_v2_0_1.Transaction memory txn,) = vm.transaction({
            mockVerifier: RiscZeroMockVerifier_v3_1_0(address(_mockVerifier)),
            nonce: bytes32(uint256(1)),
            actionCount: 1,
            consumedCount: 1,
            createdCount: 1
        });
        vm.prank(_allowedCaller1);
        ProtocolAdapter_v2_0_1(address(_pa)).execute(txn);

        ILogicRefDenylist.DeniedLogicRef[] memory deniedLogicRefs = new ILogicRefDenylist.DeniedLogicRef[](1);
        deniedLogicRefs[0] = ILogicRefDenylist.DeniedLogicRef({logicRef: _DENIED_LOGIC_REF, consumed: true});
        vm.startPrank(_OWNER);
        _pa.denyLogicRefs(deniedLogicRefs);
        _pa.setKindTreeRoot(_KIND_TREE_ROOT);
        _pa.pause();
        vm.stopPrank();

        bytes32 nullifier = TxGen_v2_0_1.collectNullifiers(txn)[0];
        bytes32 latestRoot = _pa.latestCommitmentTreeRoot();
        uint256 commitmentCount = _pa.commitmentCount();
        address deployedImplementation = Upgrades.getImplementationAddress(address(_pa));

        Options memory opts;
        opts.constructorData = abi.encode(_router, _mockVerifier.SELECTOR());
        opts.referenceContract = _V2_0_1_IMPLEMENTATION;
        Upgrades.upgradeProxy({
            proxy: address(_pa), contractName: _SOURCE_IMPLEMENTATION, data: "", opts: opts, tryCaller: _OWNER
        });

        assertNotEq(
            Upgrades.getImplementationAddress(address(_pa)),
            deployedImplementation,
            "the proxy should run the implementation of this source"
        );
        assertEq(_pa.owner(), _OWNER, "the owner should survive the upgrade");
        assertTrue(_pa.paused(), "the pause should survive the upgrade");
        assertEq(_pa.latestCommitmentTreeRoot(), latestRoot, "the latest root should survive the upgrade");
        assertEq(_pa.commitmentCount(), commitmentCount, "the commitment count should survive the upgrade");
        assertTrue(_pa.isNullifierContained(nullifier), "the nullifier should survive the upgrade");
        assertEq(_pa.getKindTreeRoot(), _KIND_TREE_ROOT, "the kind tree root should survive the upgrade");
        assertTrue(_pa.isLogicRefDenied(_DENIED_LOGIC_REF, true), "the denial should survive the upgrade");
    }

    function _artifactSourcePath(string memory artifactPath) internal view returns (string memory sourcePath) {
        sourcePath = vm.parseJsonString(vm.readFile(artifactPath), ".ast.absolutePath");
    }
}
