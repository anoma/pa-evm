// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ERC1967Proxy} from "@openzeppelin-contracts-5.7.0/proxy/ERC1967/ERC1967Proxy.sol";
import {ProtocolAdapter as DeployedProtocolAdapter} from "anoma-pa-evm-2.0.0/src/ProtocolAdapter.sol";
import {DeployRiscZeroContractsMock} from "anoma-risc0-deployments-2.0.1/test/script/DeployRiscZeroContractsMock.s.sol";
import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/test/RiscZeroMockVerifier.sol";

import {ILogicRefDenylist} from "../src/interfaces/ILogicRefDenylist.sol";
import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {TxGen} from "./libs/TxGen.sol";

/// @notice Upgrades a proxy from the deployed implementation, taken from the published `anoma-pa-evm` package, to the
/// implementation of this source.
/// @dev Both sources are named `ProtocolAdapter.sol`, so forge writes the package's artifact under `out/src/` and
/// resolves a bare `ProtocolAdapter.sol` to neither. The names below are artifact paths, checked in `setUp`.
contract ProtocolAdapterDeployedUpgradeTest is Test {
    using TxGen for Vm;

    string internal constant _SOURCE_IMPLEMENTATION = "out/ProtocolAdapter.sol/ProtocolAdapter.json";
    string internal constant _DEPLOYED_IMPLEMENTATION_ARTIFACT = "out/src/ProtocolAdapter.sol/ProtocolAdapter.json";

    /// @notice The plugin reads the file name of this format as a path below `out/`, so it names the package's artifact.
    string internal constant _DEPLOYED_IMPLEMENTATION = "src/ProtocolAdapter.sol:ProtocolAdapter";

    address internal constant _OWNER = address(uint160(1));
    bytes32 internal constant _DENIED_LOGIC_REF = keccak256("DENIED_LOGIC_REF");
    bytes32 internal constant _KIND_TREE_ROOT = keccak256("KIND_TREE_ROOT");

    RiscZeroVerifierRouter internal _router;
    RiscZeroMockVerifier internal _mockVerifier;
    ProtocolAdapter internal _pa;

    function setUp() public {
        assertEq(
            _artifactSourcePath(_SOURCE_IMPLEMENTATION),
            "src/ProtocolAdapter.sol",
            "the source implementation artifact should come from this source"
        );
        assertEq(
            _artifactSourcePath(_DEPLOYED_IMPLEMENTATION_ARTIFACT),
            "dependencies/anoma-pa-evm-2.0.0/src/ProtocolAdapter.sol",
            "the deployed implementation artifact should come from the package"
        );

        (_router,, _mockVerifier) = new DeployRiscZeroContractsMock().run();

        DeployedProtocolAdapter deployedImplementation = new DeployedProtocolAdapter({
            riscZeroVerifierRouter: address(_router), riscZeroVerifierSelector: _mockVerifier.SELECTOR()
        });
        _pa = ProtocolAdapter(
            address(
                new ERC1967Proxy(
                    address(deployedImplementation), abi.encodeCall(DeployedProtocolAdapter.initialize, (_OWNER))
                )
            )
        );
    }

    function test_upgrade_from_the_deployed_implementation_keeps_the_storage_layout_and_the_state() public {
        (IProtocolAdapter.Transaction memory txn,) = vm.transaction({
            mockVerifier: _mockVerifier, nonce: bytes32(uint256(1)), actionCount: 1, consumedCount: 1, createdCount: 1
        });
        _pa.execute(txn);

        ILogicRefDenylist.DeniedLogicRef[] memory deniedLogicRefs = new ILogicRefDenylist.DeniedLogicRef[](1);
        deniedLogicRefs[0] = ILogicRefDenylist.DeniedLogicRef({logicRef: _DENIED_LOGIC_REF, consumed: true});
        vm.startPrank(_OWNER);
        _pa.denyLogicRefs(deniedLogicRefs);
        _pa.setKindTreeRoot(_KIND_TREE_ROOT);
        _pa.pause();
        vm.stopPrank();

        bytes32 nullifier = TxGen.collectNullifiers(txn)[0];
        bytes32 latestRoot = _pa.latestCommitmentTreeRoot();
        uint256 commitmentCount = _pa.commitmentCount();
        address deployedImplementation = Upgrades.getImplementationAddress(address(_pa));

        Options memory opts;
        opts.constructorData = abi.encode(_router, _mockVerifier.SELECTOR());
        opts.referenceContract = _DEPLOYED_IMPLEMENTATION;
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
