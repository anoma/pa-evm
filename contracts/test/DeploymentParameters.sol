// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Parameters} from "../script/libs/Parameters.sol";

/// @title DeploymentParameters
/// @author Anoma Foundation, 2026
/// @notice Exposes the deployment parameters through getters, so the bindings tests read the values the scripts hold
/// instead of restating them.
/// @custom:security-contact security@anoma.foundation
contract DeploymentParameters {
    /// @notice Returns the CREATE2 salt for the staging environment proxy deployment.
    /// @return salt The staging proxy salt.
    function PROXY_SALT_STAGING() external pure returns (bytes32 salt) {
        salt = Parameters.PROXY_SALT_STAGING;
    }

    /// @notice Returns the CREATE2 salt for the production environment proxy deployment.
    /// @return salt The production proxy salt.
    function PROXY_SALT_PRODUCTION() external pure returns (bytes32 salt) {
        salt = Parameters.PROXY_SALT_PRODUCTION;
    }

    /// @notice Returns the CREATE2 salt for the implementation deployment.
    /// @return salt The implementation salt, shared by both environments.
    function IMPLEMENTATION_SALT() external pure returns (bytes32 salt) {
        salt = Parameters.IMPLEMENTATION_SALT;
    }

    /// @notice Returns the deployment wallet.
    /// @return wallet The deployment wallet, which owns the staging proxies.
    function DEPLOYMENT_WALLET() external pure returns (address wallet) {
        wallet = Parameters.DEPLOYMENT_WALLET;
    }

    /// @notice Returns the protocol adapter multisig.
    /// @return multisig The Safe that owns the production proxies and every legacy protocol adapter.
    function PA_MULTISIG() external pure returns (address multisig) {
        multisig = Parameters.PA_MULTISIG;
    }

    /// @notice Returns the allowed callers of the implementations of an environment.
    /// @param isProduction Whether to return the production or the staging allowed callers.
    /// @return allowedCaller1 The first allowed caller.
    /// @return allowedCaller2 The second allowed caller.
    function allowedCallers(bool isProduction) external pure returns (address allowedCaller1, address allowedCaller2) {
        (allowedCaller1, allowedCaller2) = Parameters.allowedCallers(isProduction);
    }
}
