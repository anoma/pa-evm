[![Contracts Tests](https://github.com/anoma/pa-evm/actions/workflows/contracts.yml/badge.svg)](https://github.com/anoma/pa-evm/actions/workflows/contracts.yml) [![soldeer.xyz](https://img.shields.io/badge/soldeer.xyz-anoma--pa--evm-blue?logo=ethereum)](https://soldeer.xyz/project/anoma-pa-evm) [![License](https://img.shields.io/badge/license-MIT-blue)](https://raw.githubusercontent.com/anoma/pa-evm/refs/heads/main/contracts/LICENSE)

# Anoma EVM Protocol Adapter Contract

The protocol adapter contract written in Solidity enabling Anoma Resource Machine transaction settlement on EVM-compatible chains.

## Prerequisites

1. Get an up-to-date version of [Foundry](https://github.com/foundry-rs/foundry) with

   ```sh
   curl -L https://foundry.paradigm.xyz | sh
   foundryup
   ```

2. Optionally, to lint the contracts, install [solhint](https://github.com/protofire/solhint) using a JS package manager such as [Bun](https://bun.com/) with

   ```sh
   curl -fsSL https://bun.sh/install | sh
   bun install
   ```

3. Optionally, for static analysis, install [Slither](https://github.com/crytic/slither) with

   ```sh
   python3 -m pip install slither-analyzer
   ```

   or brew

   ```sh
   brew install slither-analyzer
   ```

## Usage

#### Installation

Change the directory to the `contracts` folder with `cd contracts` and run

```sh
forge soldeer install
```

#### Build

To compile the contracts, run

```sh
forge build
```

#### Tests & Coverage

To run the tests, run

```sh
forge test
```

To show the coverage report, run

```sh
forge coverage
```

Append the

- `--no-match-coverage "(script|test|draft)"` to exclude scripts, tests, and drafts,
- `--report lcov` to generate the `lcov.info` file that can be used by code review tooling.

#### Gas Report

[`docs/gas-report.md`](../docs/gas-report.md) lists the gas use of each external function of the contracts that `gas_reports` in `foundry.toml` names. The numbers come from the calls in the `test_` unit tests, not from fuzz or invariant runs. CI fails if the file is out of date, so the diff of a pull request shows its gas changes. To update the file, run from the repository root

```sh
just contracts-gen-gas-report
```

#### Linting & Static Analysis

As a prerequisite, install the

- `solhint` linter (see https://github.com/protofire/solhint)
- `slither` static analyzer (see https://github.com/crytic/slither)

To run the linters and static analyzer, run

```sh
forge lint --deny notes && \
bunx solhint --config .solhint.json 'src/**/*.sol' && \
bunx solhint --config .solhint.other.json 'script/**/*.sol' 'test/**/*.sol' && \
slither .
```

`forge lint` runs its full rule set on `src` only. solhint checks `src` for the rules that `forge lint` lacks, and checks `script` and `test` with the relaxed `.solhint.other.json`. slither skips `assembly`, `calls-loop` and `locked-ether`, because `forge lint` reports every site that slither reports for them.

#### Rust Bindings

To regenerate the Rust bindings (see the [forge bind](https://getfoundry.sh/forge/reference/bind/) documentation), run `just contracts-gen-bindings` from the repository root. It builds only the files of the contracts that get bindings: with `via_ir`, the set of compiled files changes the bytecode, and a verifier such as Etherscan or Sourcify compiles a contract with its own imports only.

#### Creation Code Hashes

[`creation-code-hashes.json`](./creation-code-hashes.json) records the keccak256 hash of the creation code of the protocol adapter and of the ERC-1967 proxy. The deploy and upgrade scripts revert before they send a transaction if the code in `out-implementation/` has another hash, for example because the source changed or another compiler built it. After a change to the contracts, run `just contracts-gen-code-hashes` from the repository root. CI checks the file with `just contracts-code-hashes-check`.

#### Documentation

Run

```sh
forge doc
```

#### Deployment

The scripts deploy and predict the protocol adapter and the ERC-1967 proxy from `out-implementation/`, which `just contracts-build-implementation` writes. The recipes below run this build first. Before a plain `forge script`, run it yourself: a script reverts if the code in `out-implementation/` does not have the recorded hash.

To simulate the deployment of the implementation and a proxy, run

```sh
export IS_PRODUCTION=<true|false>
just contracts-simulate-proxy <CHAIN>
```

To deploy them, run

```sh
just contracts-deploy-proxy <ACCOUNT_NAME> <CHAIN>
```

`<ACCOUNT_NAME>` is a keystore that you imported with `cast wallet import` (see `cast wallet --help`).

#### Block Explorer Verification

To verify the implementation and the proxy on Sourcify and Etherscan, set `ETHERSCAN_API_KEY` and run

```sh
just contracts-verify-deployment <IMPLEMENTATION_ADDRESS> <PROXY_ADDRESS> <CHAIN>
```

`just contracts-verify-impl` and `just contracts-verify-proxy` verify one contract. Do not use the `--verify` flag of `forge script`: it looks for the contract in the compile of the script, which can have other code than `out-implementation/`.
