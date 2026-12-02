// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {DeployRiscZeroContractsMock} from "anoma-risc0-deployments-2.0.1/test/script/DeployRiscZeroContractsMock.s.sol";
import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/test/RiscZeroMockVerifier.sol";

import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {TxGen} from "./libs/TxGen.sol";

contract ProtocolAdapterAllowedCallersTest is Test {
    using TxGen for Vm;

    address internal constant _OWNER = address(uint160(1));

    RiscZeroVerifierRouter internal _router;
    RiscZeroMockVerifier internal _mockVerifier;
    ProtocolAdapter internal _mockPa;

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
    }

    function test_execute_executes_a_transaction_of_the_first_allowed_caller() public {
        _expectExecution({caller: _mockPa.ALLOWED_CALLER_1()});
    }

    function test_execute_executes_a_transaction_of_the_second_allowed_caller() public {
        _expectExecution({caller: _mockPa.ALLOWED_CALLER_2()});
    }

    function testFuzz_execute_reverts_for_a_caller_that_is_not_allowed(address caller) public {
        vm.assume(caller != _mockPa.ALLOWED_CALLER_1() && caller != _mockPa.ALLOWED_CALLER_2());
        IProtocolAdapter.Transaction memory txn = _transaction();

        vm.prank(caller);
        vm.expectRevert(abi.encodeWithSelector(ProtocolAdapter.CallerNotAllowed.selector, caller), address(_mockPa));
        _mockPa.execute(txn);
    }

    function test_execute_reverts_for_the_owner() public {
        IProtocolAdapter.Transaction memory txn = _transaction();

        vm.prank(_OWNER);
        vm.expectRevert(abi.encodeWithSelector(ProtocolAdapter.CallerNotAllowed.selector, _OWNER), address(_mockPa));
        _mockPa.execute(txn);
    }

    function _expectExecution(address caller) internal {
        IProtocolAdapter.Transaction memory txn = _transaction();

        vm.prank(caller);
        vm.expectEmit(address(_mockPa));
        emit IProtocolAdapter.TransactionExecuted({transactionId: TxGen.transactionId(txn)});
        _mockPa.execute(txn);
    }

    function _transaction() internal returns (IProtocolAdapter.Transaction memory txn) {
        (txn,) = vm.transaction({
            mockVerifier: _mockVerifier, nonce: bytes32(uint256(1)), actionCount: 1, consumedCount: 1, createdCount: 1
        });
    }
}
