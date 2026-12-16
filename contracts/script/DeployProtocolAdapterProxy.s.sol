// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {DeployProtocolAdapterImplementation} from "./DeployProtocolAdapterImplementation.s.sol";
import {CreationCodes} from "./libs/CreationCodes.sol";
import {DeploymentsJson} from "./libs/DeploymentsJson.sol";
import {Parameters} from "./libs/Parameters.sol";
import {RecordedDeploymentsScript} from "./RecordedDeploymentsScript.s.sol";

/// @title DeployProtocolAdapterProxy
/// @author Anoma Foundation, 2026
/// @notice A script to deploy the protocol adapter implementation and an ERC-1967 proxy pointing to it on supported
/// networks.
/// @custom:security-contact security@anoma.foundation
contract DeployProtocolAdapterProxy is RecordedDeploymentsScript {
    /// @notice The CREATE2 salt for the staging environment proxy deployment.
    bytes32 public constant PROXY_SALT_STAGING = Parameters.PROXY_SALT_STAGING;

    /// @notice The CREATE2 salt for the production environment proxy deployment.
    bytes32 public constant PROXY_SALT_PRODUCTION = Parameters.PROXY_SALT_PRODUCTION;

    /// @notice The staging environment proxy owner — the deployment wallet, upgrading instantly.
    address public constant PROXY_OWNER_STAGING = Parameters.DEPLOYMENT_WALLET;

    /// @notice The production environment proxy owner — the Safe multisig queueing upgrades.
    address public constant PROXY_OWNER_PRODUCTION = Parameters.PA_MULTISIG;

    /// @notice The artifact of the ERC-1967 proxy, which `just contracts-build-implementation` writes.
    /// @dev The compile of the proxy and its imports only, which a verifier reproduces.
    string public constant PROXY_ARTIFACT = CreationCodes._ERC1967_PROXY_ARTIFACT;

    /// @notice Thrown if the environment already has a deployment recorded for this chain.
    error DeploymentAlreadyRecorded(string environment, uint256 chainId);

    /// @notice Thrown if the proxy of this source version is already deployed.
    error ProxyAlreadyDeployed(address proxy);

    /// @notice Thrown if the proxy is not deployed at the predicted address.
    error ProxyNotAtPredictedAddress(address predicted, address proxy);

    /// @notice Deploys an ERC-1967 proxy pointing to the protocol adapter implementation deterministically. The
    /// implementation is validated for upgrade safety and deployed first, unless the other environment deployed it
    /// already.
    /// @param isProduction Whether to deploy the production or the staging environment proxy, selecting the CREATE2
    /// salt and the owner receiving the authority to pause the protocol adapter and to authorize upgrades.
    /// @return proxy The protocol adapter proxy contract to interact with.
    /// @return implementation The protocol adapter implementation contract the proxy delegates to.
    /// @return initializerData The proxy constructor's initializer data, to record in `deployments.json`.
    /// @return creationCode The ERC-1967 proxy creation code, to record in `deployments.json`.
    function run(bool isProduction)
        public
        returns (address proxy, address implementation, bytes memory initializerData, bytes memory creationCode)
    {
        DeployProtocolAdapterImplementation implementationDeployScript = new DeployProtocolAdapterImplementation();

        bytes32 salt = isProduction ? PROXY_SALT_PRODUCTION : PROXY_SALT_STAGING;
        address predicted;

        // Checks
        {
            require(
                _recordedProxy(isProduction) == address(0),
                DeploymentAlreadyRecorded(DeploymentsJson.environment(isProduction), block.chainid)
            );

            (implementation,) = implementationDeployScript.predict();

            (predicted, initializerData, creationCode) =
                _predict({salt: salt, implementation: implementation, isProduction: isProduction});
            require(predicted.code.length == 0, ProxyAlreadyDeployed({proxy: predicted}));
        }

        // Deployment
        if (implementation.code.length == 0) {
            implementationDeployScript.run();
        }

        vm.startBroadcast();
        proxy = vm.deployCode(PROXY_ARTIFACT, abi.encode(implementation, initializerData), salt);
        vm.stopBroadcast();

        // Forge deploys from the sender if it cannot load the CREATE2 factory from the RPC; the revert sends nothing.
        require(proxy == predicted, ProxyNotAtPredictedAddress({predicted: predicted, proxy: proxy}));
    }

    /// @notice Predicts the deterministic address the proxy of this source version deploys to.
    /// @param isProduction Whether to predict the production or the staging environment proxy.
    /// @return proxy The predicted protocol adapter proxy contract address.
    /// @return implementation The predicted implementation contract address the proxy commits to.
    function predict(bool isProduction) public returns (address proxy, address implementation) {
        bytes32 salt = isProduction ? PROXY_SALT_PRODUCTION : PROXY_SALT_STAGING;

        (implementation,) = new DeployProtocolAdapterImplementation().predict();

        (proxy,,) = _predict({salt: salt, implementation: implementation, isProduction: isProduction});
    }

    /// @notice Derives the deterministic proxy address and the constructor arguments it commits to.
    /// @param salt The CREATE2 salt of the environment.
    /// @param implementation The implementation contract the proxy delegates to.
    /// @param isProduction Whether to derive the production or the staging environment proxy, selecting the owner.
    /// @return proxy The deterministic protocol adapter proxy contract address.
    /// @return initializerData The proxy constructor's initializer data.
    /// @return creationCode The ERC-1967 proxy creation code.
    function _predict(bytes32 salt, address implementation, bool isProduction)
        internal
        view
        returns (address proxy, bytes memory initializerData, bytes memory creationCode)
    {
        initializerData = abi.encodeCall(
            ProtocolAdapter.initialize, (isProduction ? PROXY_OWNER_PRODUCTION : PROXY_OWNER_STAGING)
        );
        creationCode = CreationCodes.erc1967Proxy();

        bytes memory constructorArgs = abi.encode(implementation, initializerData);

        // The creation code of one fixed artifact precedes its ABI-encoded arguments, so the split is unambiguous.
        bytes memory initCode = abi.encodePacked(creationCode, constructorArgs);

        proxy = vm.computeCreate2Address({salt: salt, initCodeHash: keccak256(initCode)});
    }
}
