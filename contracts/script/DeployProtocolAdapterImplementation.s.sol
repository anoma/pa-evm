// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {RiscZeroVerifierSelectors} from "anoma-risc0-deployments-2.0.1/src/RiscZeroVerifierSelectors.sol";
import {SupportedNetworks} from "anoma-risc0-deployments-2.0.1/src/SupportedNetworks.sol";
import {Script} from "forge-std-1.17.0/src/Script.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";

import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {CreationCodes} from "./libs/CreationCodes.sol";
import {Parameters} from "./libs/Parameters.sol";

/// @title DeployProtocolAdapterImplementation
/// @author Anoma Foundation, 2026
/// @notice A script to deploy the protocol adapter implementation on supported networks.
/// @dev `SupportedNetworks` supplies the networks and their RISC Zero verifier router addresses
/// (see https://dev.risczero.com/api/3.0/blockchain-integration/contracts/verifier).
/// @custom:security-contact security@anoma.foundation
contract DeployProtocolAdapterImplementation is SupportedNetworks, Script {
    /// @notice The CREATE2 salt for the implementation deployment, shared by the staging and production environments.
    bytes32 public constant IMPLEMENTATION_SALT = Parameters.IMPLEMENTATION_SALT;

    /// @notice The artifact of the implementation, which `just contracts-build-implementation` writes.
    /// @dev The compile of `src/ProtocolAdapter.sol` and its imports only, which a verifier reproduces.
    string public constant IMPLEMENTATION_ARTIFACT = CreationCodes._PROTOCOL_ADAPTER_ARTIFACT;

    /// @notice The initialization data to pass to `upgradeToAndCall` when upgrading a proxy to this implementation: a
    /// call that reverts unless the RISC Zero verifier of the implementation is active.
    bytes public constant INITIALIZATION_DATA = abi.encodeCall(ProtocolAdapter.requireActiveRiscZeroVerifier, ());

    /// @notice Thrown if the implementation of the current source version is not deployed yet.
    error ImplementationNotDeployed(address implementation);

    /// @notice Thrown if the implementation of the current source version is already deployed.
    error ImplementationAlreadyDeployed(address implementation);

    /// @notice Thrown if the implementation is not deployed at the predicted address.
    error ImplementationNotAtPredictedAddress(address predicted, address implementation);

    /// @notice Validates the protocol adapter implementation for upgrade safety and deploys it on supported networks.
    /// @return implementation The protocol adapter implementation contract.
    function run() public returns (address implementation) {
        (address predicted, bytes memory constructorData) = predict();
        require(predicted.code.length == 0, ImplementationAlreadyDeployed({implementation: predicted}));

        Options memory opts;
        opts.constructorData = constructorData;

        Upgrades.validateImplementation("ProtocolAdapter.sol", opts);

        vm.startBroadcast();
        implementation = vm.deployCode(IMPLEMENTATION_ARTIFACT, constructorData, IMPLEMENTATION_SALT);
        vm.stopBroadcast();

        // Forge deploys from the sender if it cannot load the CREATE2 factory from the RPC; the revert sends nothing.
        require(
            implementation == predicted,
            ImplementationNotAtPredictedAddress({predicted: predicted, implementation: implementation})
        );
    }

    /// @notice Predicts the deterministic address the implementation of this source version deploys to.
    /// @return implementation The predicted implementation contract address.
    /// @return constructorData The constructor arguments the predicted address commits to.
    function predict() public view returns (address implementation, bytes memory constructorData) {
        (implementation, constructorData) = predict(block.chainid);
    }

    /// @notice Predicts the deterministic address the implementation of this source version deploys to on a supported
    /// network, which needs no fork of it — the router is the only per-chain constructor argument.
    /// @param chainId The chain ID of the supported network.
    /// @return implementation The predicted implementation contract address.
    /// @return constructorData The constructor arguments the predicted address commits to.
    function predict(uint256 chainId) public view returns (address implementation, bytes memory constructorData) {
        Data memory data = _riscZeroVerifierRouters[_supportedNetworks[chainId]];
        require(address(data.router) != address(0), UnsupportedNetwork({chainId: chainId}));

        bytes32 salt = IMPLEMENTATION_SALT;
        constructorData = abi.encode(address(data.router), RiscZeroVerifierSelectors._GROTH16_VERIFIER_SELECTOR);
        // The creation code of one fixed artifact precedes its ABI-encoded arguments, so the split is unambiguous.
        bytes memory initCode = abi.encodePacked(CreationCodes.protocolAdapter(), constructorData);

        implementation = vm.computeCreate2Address({salt: salt, initCodeHash: keccak256(initCode)});
    }

    /// @notice Returns the implementation of this source version, and reverts unless it is deployed.
    /// @return implementation The deployed implementation contract.
    function deployed() public view returns (address implementation) {
        (implementation,) = predict();
        require(implementation.code.length != 0, ImplementationNotDeployed({implementation: implementation}));
    }
}
