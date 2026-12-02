// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {OwnableUpgradeable} from "@openzeppelin-contracts-upgradeable-5.7.0/access/OwnableUpgradeable.sol";
import {DeployRiscZeroContractsMock} from "anoma-risc0-deployments-2.0.1/test/script/DeployRiscZeroContractsMock.s.sol";
import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/test/RiscZeroMockVerifier.sol";

import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {KindTreeRoot} from "../src/state/KindTreeRoot.sol";
import {TxGen} from "./libs/TxGen.sol";

contract ProtocolAdapterKindTreeRootTest is Test {
    using TxGen for Vm;

    address internal constant _OWNER = address(uint160(1));
    bytes32 internal constant _STORED_ROOT = bytes32(uint256(42));
    bytes32 internal constant _REPLACED_ROOT = bytes32(uint256(_STORED_ROOT) - 1);

    RiscZeroVerifierRouter internal _router;
    RiscZeroMockVerifier internal _mockVerifier;
    ProtocolAdapter internal _mockPa;
    address internal _caller;

    function setUp() public {
        (_router,, _mockVerifier) = new DeployRiscZeroContractsMock().run();

        Options memory opts;
        opts.constructorData = abi.encode(
            _router, _mockVerifier.SELECTOR(), makeAddr("first allowed caller"), makeAddr("second allowed caller")
        );

        _mockPa = ProtocolAdapter(
            Upgrades.deployUUPSProxy(
                "out/ProtocolAdapter.sol/ProtocolAdapter.json",
                abi.encodeCall(ProtocolAdapter.initialize, (_OWNER)),
                opts
            )
        );
        _caller = _mockPa.ALLOWED_CALLER_1();
    }

    function testFuzz_setKindTreeRoot_reverts_for_non_owners(address caller) public {
        vm.assume(caller != _OWNER);

        vm.prank(caller);
        vm.expectRevert(abi.encodeWithSelector(OwnableUpgradeable.OwnableUnauthorizedAccount.selector, caller));
        _mockPa.setKindTreeRoot(bytes32(uint256(1)));
    }

    function test_execute_executes_a_transaction_proven_against_the_stored_kind_tree() public {
        _setKindTreeRoot(_STORED_ROOT);

        IProtocolAdapter.Transaction memory txn = _transaction(_STORED_ROOT);

        vm.expectEmit(address(_mockPa));
        emit IProtocolAdapter.TransactionExecuted({transactionId: TxGen.transactionId(txn)});
        vm.prank(_caller);
        _mockPa.execute(txn);
    }

    function test_execute_executes_a_transaction_proven_against_the_empty_kind_tree() public {
        assertNotEq(_STORED_ROOT, _mockPa.EMPTY_KIND_TREE_ROOT(), "the stored kind tree must not be empty");
        _setKindTreeRoot(_STORED_ROOT);

        IProtocolAdapter.Transaction memory txn = _transaction(_mockPa.EMPTY_KIND_TREE_ROOT());

        vm.expectEmit(address(_mockPa));
        emit IProtocolAdapter.TransactionExecuted({transactionId: TxGen.transactionId(txn)});
        vm.prank(_caller);
        _mockPa.execute(txn);
    }

    function test_execute_reverts_for_a_transaction_proven_against_a_replaced_kind_tree() public {
        assertNotEq(_REPLACED_ROOT, _mockPa.EMPTY_KIND_TREE_ROOT(), "the replaced kind tree must not be empty");
        _setKindTreeRoot(_REPLACED_ROOT);
        IProtocolAdapter.Transaction memory txn = _transaction(_REPLACED_ROOT);

        _setKindTreeRoot(_STORED_ROOT);

        vm.expectRevert(
            abi.encodeWithSelector(KindTreeRoot.UnacceptedKindTreeRoot.selector, _REPLACED_ROOT), address(_mockPa)
        );
        vm.prank(_caller);
        _mockPa.execute(txn);
    }

    function _setKindTreeRoot(bytes32 kindTreeRoot) internal {
        vm.prank(_OWNER);
        _mockPa.setKindTreeRoot(kindTreeRoot);
    }

    function _transaction(bytes32 kindTreeRoot) internal returns (IProtocolAdapter.Transaction memory txn) {
        (txn,) =
            vm.transaction({mockVerifier: _mockVerifier, nonce: 0, actionCount: 1, consumedCount: 1, createdCount: 1});
        txn = TxGen.transactionAggregation({mockVerifier: _mockVerifier, txn: txn, kindTreeRoot: kindTreeRoot});
    }
}
