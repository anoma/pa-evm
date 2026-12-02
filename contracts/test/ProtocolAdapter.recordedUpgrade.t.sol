// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ERC1967Utils} from "@openzeppelin-contracts-5.7.0/proxy/ERC1967/ERC1967Utils.sol";
import {UUPSUpgradeable} from "@openzeppelin-contracts-5.7.0/proxy/utils/UUPSUpgradeable.sol";
import {OwnableUpgradeable} from "@openzeppelin-contracts-upgradeable-5.7.0/access/OwnableUpgradeable.sol";
import {IImplementation} from "anoma-forwarder-bases-3.1.1/src/interfaces/IImplementation.sol";
import {IVersion} from "anoma-forwarder-bases-3.1.1/src/interfaces/IVersion.sol";
import {ProtocolAdapter as ProtocolAdapter_v2_0_1} from "anoma-pa-evm-2.0.1/src/ProtocolAdapter.sol";
import {Test} from "forge-std-1.17.0/src/Test.sol";

import {DeploymentsJson} from "../script/libs/DeploymentsJson.sol";
import {Parameters} from "../script/libs/Parameters.sol";
import {RecordedDeployments} from "../script/libs/RecordedDeployments.sol";
import {ICommitmentTree} from "../src/interfaces/ICommitmentTree.sol";
import {IKindTreeRoot} from "../src/interfaces/IKindTreeRoot.sol";
import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";

/// @notice Upgrades each recorded protocol adapter proxy to the implementation of this source and checks its state.
/// @dev Forge cannot fork Monad and the other networks in one run. So the node of each network runs the calls against
/// the live storage, with a state override that gives the implementation of this source its code.
contract ProtocolAdapterRecordedUpgradeTest is Test {
    /// @notice The state that an upgrade must keep.
    struct State {
        address owner;
        bool paused;
        bytes32 latestCommitmentTreeRoot;
        uint256 commitmentCount;
        bytes32[] commitmentTreeLeftSiblings;
        bytes32 kindTreeRoot;
    }

    /// @notice The supported chain IDs mapped to the network names aliasing their RPC endpoints in `foundry.toml`.
    mapping(uint256 chainId => string networkName) internal _supportedNetworks;

    /// @notice Skips the test unless the recorded proxies are upgraded to this source in the test.
    modifier onlyRecordedUpgrades() {
        vm.skip(!vm.envOr("VERIFY_RECORDED_UPGRADES", false), "VERIFY_RECORDED_UPGRADES is not set");
        _;
    }

    /// @notice Initializes the supported networks.
    constructor() {
        _supportedNetworks[1] = "mainnet";
        _supportedNetworks[10] = "optimism";
        _supportedNetworks[56] = "bsc";
        _supportedNetworks[97] = "bsc-testnet";
        _supportedNetworks[143] = "monad";
        _supportedNetworks[988] = "stable-mainnet";
        _supportedNetworks[4217] = "tempo";
        _supportedNetworks[4326] = "megaeth";
        _supportedNetworks[8453] = "base";
        _supportedNetworks[10143] = "monad-testnet";
        _supportedNetworks[42161] = "arbitrum";
        _supportedNetworks[42431] = "tempo-moderato";
        _supportedNetworks[84532] = "base-sepolia";
        _supportedNetworks[421614] = "arbitrum-sepolia";
        _supportedNetworks[11155111] = "sepolia";
        _supportedNetworks[11155420] = "optimism-sepolia";
    }

    function test_upgrade_of_the_recorded_staging_proxies_keeps_their_state() public onlyRecordedUpgrades {
        _expectUpgradesKeepTheState({isProduction: false});
    }

    function test_upgrade_of_the_recorded_production_proxies_keeps_their_state() public onlyRecordedUpgrades {
        _expectUpgradesKeepTheState({isProduction: true});
    }

    /// @notice The deployed upgrade test upgrades from the `anoma-pa-evm` package, so the package must have the version
    /// that production runs. After a release, production runs the version of this source until the next version bump.
    /// During a rollout, the production proxies run two versions.
    function test_a_recorded_production_proxy_runs_the_version_of_the_anoma_pa_evm_package_or_of_this_source()
        public
        onlyRecordedUpgrades
    {
        address riscZeroVerifierRouter = makeAddr("RISC Zero verifier router");
        bytes4 riscZeroVerifierSelector = bytes4(keccak256("RISC Zero verifier selector"));
        address allowedCaller1 = makeAddr("first allowed caller");
        address allowedCaller2 = makeAddr("second allowed caller");
        string memory packageVersion = new ProtocolAdapter_v2_0_1({
            riscZeroVerifierRouter: riscZeroVerifierRouter,
            riscZeroVerifierSelector: riscZeroVerifierSelector,
            allowedCaller1: allowedCaller1,
            allowedCaller2: allowedCaller2
        }).VERSION();
        string memory sourceVersion = new ProtocolAdapter({
            riscZeroVerifierRouter: riscZeroVerifierRouter,
            riscZeroVerifierSelector: riscZeroVerifierSelector,
            allowedCaller1: allowedCaller1,
            allowedCaller2: allowedCaller2
        }).VERSION();
        RecordedDeployments.Deployment[] memory deployments = RecordedDeployments.deployments({isProduction: true});

        string memory productionVersions = "";
        for (uint256 i = 0; i < deployments.length; ++i) {
            string memory version = abi.decode(
                _call({
                    chainId: deployments[i].chainId,
                    from: address(0),
                    target: deployments[i].proxy.addr,
                    data: abi.encodeCall(IVersion.VERSION, ()),
                    stateOverride: ""
                }),
                (string)
            );
            if (
                keccak256(bytes(version)) == keccak256(bytes(packageVersion))
                    || keccak256(bytes(version)) == keccak256(bytes(sourceVersion))
            ) {
                return;
            }
            productionVersions = string.concat(productionVersions, " ", version);
        }

        fail(
            string.concat(
                string.concat("the anoma-pa-evm package has version ", packageVersion, " and this source "),
                sourceVersion,
                string.concat(", but production runs", productionVersions)
            )
        );
    }

    /// @notice Checks for each recorded proxy of an environment that its owner can upgrade it to the implementation of
    /// this source, and that the state reads the same after the upgrade.
    /// @param isProduction Whether to check the production or the staging environment.
    function _expectUpgradesKeepTheState(bool isProduction) internal {
        RecordedDeployments.Deployment[] memory deployments = RecordedDeployments.deployments(isProduction);
        assertGt(deployments.length, 0, "the environment should record a deployment");
        (address allowedCaller1, address allowedCaller2) = Parameters.allowedCallers(isProduction);

        for (uint256 i = 0; i < deployments.length; ++i) {
            uint256 chainId = deployments[i].chainId;
            address proxy = deployments[i].proxy.addr;
            string memory context = _deploymentContext({isProduction: isProduction, chainId: chainId});

            State memory deployed = _state({chainId: chainId, proxy: proxy, stateOverride: ""});

            ProtocolAdapter implementation = new ProtocolAdapter({
                riscZeroVerifierRouter: abi.decode(
                    _call({
                        chainId: chainId,
                        from: address(0),
                        target: proxy,
                        data: abi.encodeCall(IProtocolAdapter.RISC_ZERO_VERIFIER_ROUTER, ()),
                        stateOverride: ""
                    }),
                    (address)
                ),
                riscZeroVerifierSelector: abi.decode(
                    _call({
                        chainId: chainId,
                        from: address(0),
                        target: proxy,
                        data: abi.encodeCall(IProtocolAdapter.RISC_ZERO_VERIFIER_SELECTOR, ()),
                        stateOverride: ""
                    }),
                    (bytes4)
                ),
                allowedCaller1: allowedCaller1,
                allowedCaller2: allowedCaller2
            });
            string memory implementationCode = _member({
                key: vm.toString(address(implementation)),
                value: _object(_member({key: "code", value: _quote(vm.toString(address(implementation).code))}))
            });

            // Reverts unless the owner can upgrade the live proxy to the implementation of this source.
            _call({
                chainId: chainId,
                from: deployed.owner,
                target: proxy,
                data: abi.encodeCall(UUPSUpgradeable.upgradeToAndCall, (address(implementation), "")),
                stateOverride: _object(implementationCode)
            });

            string memory implementationSlot = _member({
                key: vm.toString(ERC1967Utils.IMPLEMENTATION_SLOT),
                value: _quote(vm.toString(bytes32(uint256(uint160(address(implementation))))))
            });
            string memory upgraded = _object(
                string.concat(
                    implementationCode,
                    ",",
                    _member({
                        key: vm.toString(proxy),
                        value: _object(_member({key: "stateDiff", value: _object(implementationSlot)}))
                    })
                )
            );

            assertEq(
                abi.decode(
                    _call({
                        chainId: chainId,
                        from: address(0),
                        target: proxy,
                        data: abi.encodeCall(IImplementation.getImplementation, ()),
                        stateOverride: upgraded
                    }),
                    (address)
                ),
                address(implementation),
                string.concat(context, ": the override should put the implementation of this source behind the proxy")
            );

            State memory afterUpgrade = _state({chainId: chainId, proxy: proxy, stateOverride: upgraded});
            assertEq(afterUpgrade.owner, deployed.owner, string.concat(context, ": the owner changed"));
            assertEq(afterUpgrade.paused, deployed.paused, string.concat(context, ": the pause changed"));
            assertEq(
                afterUpgrade.latestCommitmentTreeRoot,
                deployed.latestCommitmentTreeRoot,
                string.concat(context, ": the latest commitment tree root changed")
            );
            assertEq(
                afterUpgrade.commitmentCount,
                deployed.commitmentCount,
                string.concat(context, ": the commitment count changed")
            );
            assertEq(
                afterUpgrade.commitmentTreeLeftSiblings,
                deployed.commitmentTreeLeftSiblings,
                string.concat(context, ": the commitment tree left siblings changed")
            );
            assertEq(
                afterUpgrade.kindTreeRoot, deployed.kindTreeRoot, string.concat(context, ": the kind tree root changed")
            );
            assertTrue(
                abi.decode(
                    _call({
                        chainId: chainId,
                        from: address(0),
                        target: proxy,
                        data: abi.encodeCall(
                            ICommitmentTree.isCommitmentTreeRootHistorical, (deployed.latestCommitmentTreeRoot)
                        ),
                        stateOverride: upgraded
                    }),
                    (bool)
                ),
                string.concat(context, ": the latest commitment tree root should stay historical")
            );
        }
    }

    /// @notice Reads the state of a proxy through the node of its network.
    /// @param chainId The chain ID of the network.
    /// @param proxy The proxy to read.
    /// @param stateOverride The state override object for `eth_call`, or the empty string for none.
    /// @return state The state.
    function _state(uint256 chainId, address proxy, string memory stateOverride) internal returns (State memory state) {
        state.owner = abi.decode(
            _call({
                chainId: chainId,
                from: address(0),
                target: proxy,
                data: abi.encodeCall(OwnableUpgradeable.owner, ()),
                stateOverride: stateOverride
            }),
            (address)
        );
        state.paused = abi.decode(
            _call({
                chainId: chainId,
                from: address(0),
                target: proxy,
                data: abi.encodeCall(IProtocolAdapter.paused, ()),
                stateOverride: stateOverride
            }),
            (bool)
        );
        state.latestCommitmentTreeRoot = abi.decode(
            _call({
                chainId: chainId,
                from: address(0),
                target: proxy,
                data: abi.encodeCall(ICommitmentTree.latestCommitmentTreeRoot, ()),
                stateOverride: stateOverride
            }),
            (bytes32)
        );
        state.commitmentCount = abi.decode(
            _call({
                chainId: chainId,
                from: address(0),
                target: proxy,
                data: abi.encodeCall(ICommitmentTree.commitmentCount, ()),
                stateOverride: stateOverride
            }),
            (uint256)
        );
        state.commitmentTreeLeftSiblings = abi.decode(
            _call({
                chainId: chainId,
                from: address(0),
                target: proxy,
                data: abi.encodeCall(ICommitmentTree.commitmentTreeLeftSiblings, ()),
                stateOverride: stateOverride
            }),
            (bytes32[])
        );
        state.kindTreeRoot = abi.decode(
            _call({
                chainId: chainId,
                from: address(0),
                target: proxy,
                data: abi.encodeCall(IKindTreeRoot.getKindTreeRoot, ()),
                stateOverride: stateOverride
            }),
            (bytes32)
        );
    }

    /// @notice Returns the result of an `eth_call` that the node of a supported network runs on its latest block.
    /// @param chainId The chain ID of the network.
    /// @param from The caller, or the zero address for none.
    /// @param target The account to call.
    /// @param data The calldata.
    /// @param stateOverride The state override object, or the empty string for none.
    /// @return result The return data. A revert of the call fails the test.
    function _call(uint256 chainId, address from, address target, bytes memory data, string memory stateOverride)
        internal
        returns (bytes memory result)
    {
        string memory network = _supportedNetworks[chainId];
        assertGt(bytes(network).length, 0, string.concat(vm.toString(chainId), ": unsupported network"));

        string memory transaction = string.concat(
            _member({key: "to", value: _quote(vm.toString(target))}),
            ",",
            _member({key: "data", value: _quote(vm.toString(data))})
        );
        if (from != address(0)) {
            transaction = string.concat(_member({key: "from", value: _quote(vm.toString(from))}), ",", transaction);
        }
        string memory params = string.concat(_object(transaction), ",\"latest\"");
        if (bytes(stateOverride).length != 0) {
            params = string.concat(params, ",", stateOverride);
        }
        params = string.concat("[", params, "]");

        result = vm.rpc({urlOrAlias: network, method: "eth_call", params: params});
    }

    /// @notice Returns the `<environment>, <chain ID>` prefix identifying a recorded deployment in assert messages.
    /// @param isProduction Whether the deployment belongs to the production or the staging environment.
    /// @param chainId The chain ID of the deployment.
    /// @return context The assert message prefix.
    function _deploymentContext(bool isProduction, uint256 chainId) internal pure returns (string memory context) {
        context = string.concat(DeploymentsJson.environment(isProduction), ", ", vm.toString(chainId));
    }

    /// @notice Returns a JSON string.
    /// @param value The text of the string.
    /// @return json The text in quotes.
    function _quote(string memory value) internal pure returns (string memory json) {
        json = string.concat("\"", value, "\"");
    }

    /// @notice Returns a JSON object member.
    /// @param key The key of the member.
    /// @param value The JSON value of the member.
    /// @return json The `"<key>":<value>` member.
    function _member(string memory key, string memory value) internal pure returns (string memory json) {
        json = string.concat(_quote(key), ":", value);
    }

    /// @notice Returns a JSON object.
    /// @param members The comma-separated members of the object.
    /// @return json The members in braces.
    function _object(string memory members) internal pure returns (string memory json) {
        json = string.concat("{", members, "}");
    }
}
