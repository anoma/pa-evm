// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/// @title Parameters
/// @author Anoma Foundation, 2026
/// @notice The deterministic deployment parameters — the CREATE2 salts, the environment proxy owners, and the allowed
/// callers of the environment implementations. They fix where a deployment lands, who may upgrade it, and who may
/// call `execute`, so they are held once here and read by the deploy scripts, their tests, and the bindings tests
/// through `DeploymentParameters`.
/// @custom:security-contact security@anoma.foundation
library Parameters {
    /// @notice The CREATE2 salt for the staging environment proxy deployment.
    bytes32 internal constant PROXY_SALT_STAGING = "ProtocolAdapterProxyStaging";

    /// @notice The CREATE2 salt for the production environment proxy deployment.
    bytes32 internal constant PROXY_SALT_PRODUCTION = "ProtocolAdapterProxyProduction";

    /// @notice The CREATE2 salt for the implementation deployments of both environments.
    bytes32 internal constant IMPLEMENTATION_SALT = "ProtocolAdapterImpl";

    /// @notice The deployment wallet, which owns the staging proxies and upgrades them instantly.
    address internal constant DEPLOYMENT_WALLET = 0x61462bE56782568376f9cB069382EFa72764a407;

    /// @notice The protocol adapter multisig, a Safe that owns the production proxies and every legacy
    /// protocol adapter.
    address internal constant PA_MULTISIG = 0xE9082Ac8Aa2Fb27DEfDBAC604921C196b884Da10;

    /// @notice The first allowed caller of the staging implementations: the backend wallet of the staging environment.
    address internal constant ALLOWED_CALLER_1_STAGING = 0x2D3dCAc016162d4Af5ece914C55dDe305eefc26C;

    /// @notice The second allowed caller of the staging implementations: the dev wallet, which sends the test
    /// transactions.
    address internal constant ALLOWED_CALLER_2_STAGING = 0x990c1773C28B985c2cf32C0a920192bD8717C871;

    /// @notice The first allowed caller of the production implementations: a backend wallet of the production
    /// environment.
    address internal constant ALLOWED_CALLER_1_PRODUCTION = 0x05E4CDa72C7C00B1cf8afb2b0e7df01AF50AaD5c;

    /// @notice The second allowed caller of the production implementations: a backend wallet of the production
    /// environment.
    address internal constant ALLOWED_CALLER_2_PRODUCTION = 0x39De2f775967573fEFA93195CBa10f4d3A5E0f50;

    /// @notice Returns the allowed callers of the implementations of an environment.
    /// @param isProduction Whether to return the production or the staging allowed callers.
    /// @return allowedCaller1 The first allowed caller.
    /// @return allowedCaller2 The second allowed caller.
    function allowedCallers(bool isProduction) internal pure returns (address allowedCaller1, address allowedCaller2) {
        (allowedCaller1, allowedCaller2) = isProduction
            ? (ALLOWED_CALLER_1_PRODUCTION, ALLOWED_CALLER_2_PRODUCTION)
            : (ALLOWED_CALLER_1_STAGING, ALLOWED_CALLER_2_STAGING);
    }
}
