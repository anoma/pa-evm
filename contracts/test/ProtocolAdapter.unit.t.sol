// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Ownable} from "@openzeppelin-contracts-5.7.0/access/Ownable.sol";
import {Pausable} from "@openzeppelin-contracts-5.7.0/utils/Pausable.sol";

import {DeployRiscZeroContracts} from "anoma-risc0-deployments-2.0.1/script/DeployRiscZeroContracts.s.sol";
import {
    DeployRiscZeroContractsMock,
    MOCK_VERIFIER_SELECTOR
} from "anoma-risc0-deployments-2.0.1/test/script/DeployRiscZeroContractsMock.s.sol";

import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {RiscZeroGroth16Verifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/groth16/RiscZeroGroth16Verifier.sol";
import {
    RiscZeroVerifierEmergencyStop
} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierEmergencyStop.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/test/RiscZeroMockVerifier.sol";
import {LibString} from "solady-0.1.26/src/utils/LibString.sol";
import {SemVerLib} from "solady-0.1.26/src/utils/SemVerLib.sol";

import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {TxGen} from "./libs/TxGen.sol";

contract ProtocolAdapterTest is Test {
    using SemVerLib for bytes32;
    using TxGen for Vm;

    address internal constant _OWNER = address(uint160(1));
    address internal constant _UNAUTHORIZED_CALLER = address(uint160(2));

    RiscZeroVerifierRouter internal _router;
    RiscZeroVerifierEmergencyStop internal _emergencyStop;
    RiscZeroVerifierEmergencyStop internal _mockEmergencyStop;
    RiscZeroGroth16Verifier internal _verifier;
    RiscZeroMockVerifier internal _mockVerifier;

    ProtocolAdapter internal _pa;
    address internal _caller;
    bytes4 internal _verifierSelector;

    IProtocolAdapter.Transaction internal _emptyTx;

    function setUp() public {
        (_router, _emergencyStop, _verifier) =
            new DeployRiscZeroContracts().run({admin: msg.sender, guardian: msg.sender});

        (, _mockEmergencyStop, _mockVerifier) = new DeployRiscZeroContractsMock().run();
        _router.addVerifier({selector: _mockVerifier.SELECTOR(), verifier: _mockEmergencyStop});

        _verifierSelector = _verifier.SELECTOR();

        Options memory opts;
        opts.constructorData =
            abi.encode(_router, _verifierSelector, makeAddr("first allowed caller"), makeAddr("second allowed caller"));

        _pa = ProtocolAdapter(
            Upgrades.deployUUPSProxy(
                "out/ProtocolAdapter.sol/ProtocolAdapter.json",
                abi.encodeCall(ProtocolAdapter.initialize, (_OWNER)),
                opts
            )
        );
        _caller = _pa.ALLOWED_CALLER_1();
    }

    function test_pause_stops_execution() public {
        vm.prank(_pa.owner());
        _pa.pause();

        assertTrue(_pa.paused(), "the protocol adapter should be paused");
        vm.expectRevert(Pausable.EnforcedPause.selector, address(_pa));
        vm.prank(_caller);
        _pa.execute(_emptyTx);
    }

    function test_pause_emits_the_Paused_event() public {
        vm.prank(_OWNER);

        vm.expectEmit(address(_pa));
        emit Pausable.Paused(_OWNER);
        _pa.pause();
    }

    function test_unpause_lets_execution_resume() public {
        vm.startPrank(_pa.owner());
        _pa.pause();
        _pa.unpause();
        vm.stopPrank();

        assertFalse(_pa.paused(), "the protocol adapter should be unpaused");
        // The empty transaction is rejected on its own account, not by the pause.
        vm.expectRevert(ProtocolAdapter.EmptyTransactionNotAllowed.selector, address(_pa));
        vm.prank(_caller);
        _pa.execute(_emptyTx);
    }

    function test_unpause_emits_the_Unpaused_event() public {
        vm.startPrank(_OWNER);
        _pa.pause();

        vm.expectEmit(address(_pa));
        emit Pausable.Unpaused(_OWNER);
        _pa.unpause();
        vm.stopPrank();
    }

    function test_riscZeroVerifierPaused_reports_the_paused_verifier() public {
        assertFalse(_pa.riscZeroVerifierPaused(), "the verifier should not be paused initially");

        vm.prank(_emergencyStop.owner());
        _emergencyStop.estop();

        assertTrue(_pa.riscZeroVerifierPaused(), "the verifier should be paused");
    }

    function test_riscZeroVerifierPaused_ignores_the_protocol_adapter_pause() public {
        vm.prank(_OWNER);
        _pa.pause();

        assertFalse(_pa.riscZeroVerifierPaused(), "the pause should leave the verifier untouched");
    }

    function test_pause_reverts_for_an_unauthorized_caller() public {
        vm.prank(_UNAUTHORIZED_CALLER);
        vm.expectRevert(
            abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, _UNAUTHORIZED_CALLER), address(_pa)
        );
        _pa.pause();
    }

    function test_unpause_reverts_for_an_unauthorized_caller() public {
        vm.prank(_pa.owner());
        _pa.pause();

        vm.prank(_UNAUTHORIZED_CALLER);
        vm.expectRevert(
            abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, _UNAUTHORIZED_CALLER), address(_pa)
        );
        _pa.unpause();
    }

    function test_execute_reverts_if_the_aggregation_proof_has_been_generated_with_another_unstopped_verifier() public {
        (IProtocolAdapter.Transaction memory txnWithMockProof,) =
            vm.transaction({mockVerifier: _mockVerifier, nonce: 0, actionCount: 1, consumedCount: 1, createdCount: 1});

        vm.expectRevert(
            abi.encodeWithSelector(
                ProtocolAdapter.RiscZeroVerifierSelectorMismatch.selector, _verifierSelector, MOCK_VERIFIER_SELECTOR
            ),
            address(_pa)
        );
        vm.prank(_caller);
        _pa.execute(txnWithMockProof);
    }

    function test_execute_reverts_on_an_aggregation_proof_shorter_than_the_selector() public {
        (IProtocolAdapter.Transaction memory txn,) =
            vm.transaction({mockVerifier: _mockVerifier, nonce: 0, actionCount: 1, consumedCount: 1, createdCount: 1});
        txn.aggregationProof = hex"ffffff";

        vm.expectRevert(ProtocolAdapter.RiscZeroProofTooShort.selector, address(_pa));
        vm.prank(_caller);
        _pa.execute(txn);
    }

    function test_execute_reverts_on_the_empty_transaction() public {
        vm.expectRevert(ProtocolAdapter.EmptyTransactionNotAllowed.selector, address(_pa));
        vm.prank(_caller);
        _pa.execute(_emptyTx);
    }

    function test_RISC_ZERO_VERIFIER_ROUTER_returns_the_router_address() public view {
        assertEq(_pa.RISC_ZERO_VERIFIER_ROUTER(), address(_router), "router address should match");
    }

    function test_RISC_ZERO_VERIFIER_SELECTOR_returns_the_selector() public view {
        assertEq(_pa.RISC_ZERO_VERIFIER_SELECTOR(), _verifierSelector, "verifier selector should match");
    }

    function test_getImplementation_returns_the_implementation_behind_the_proxy() public view {
        assertEq(
            _pa.getImplementation(),
            Upgrades.getImplementationAddress(address(_pa)),
            "implementation should match the ERC-1967 slot"
        );
    }

    /// @dev Called on the implementation instead of through the proxy, the ERC-1967 slot is unset.
    function test_getImplementation_returns_the_zero_address_off_the_proxy() public view {
        address implementation = Upgrades.getImplementationAddress(address(_pa));

        assertEq(ProtocolAdapter(implementation).getImplementation(), address(0), "implementation should be unset");
    }

    /// @dev Fails on a major version bump, so that the bump is deliberate.
    function test_VERSION_has_the_major_version_2() public view {
        bytes32 version = LibString.toSmallString(_pa.VERSION());

        assertGe(SemVerLib.cmp(version, "2.0.0"), 0, "the version is below 2.0.0");
        assertLt(SemVerLib.cmp(version, "3.0.0"), 0, "the version is 3.0.0 or above");
    }

    /// @dev `toSmallString` reverts if the version does not fit into `bytes32`, which `SemVerLib` comparisons
    /// and the deployment canaries rely on.
    function test_VERSION_fits_into_bytes32() public view {
        LibString.toSmallString(_pa.VERSION());
    }
}
