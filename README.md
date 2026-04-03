# Upgradable Todo Contract

An upgradable todo list smart contract built with Foundry and OpenZeppelin.

## Contracts

- **TodoV1**: Base todo contract with create, edit, complete, and delete functionality
- **TodoV2**: Upgraded version with reset capability and completed todo tracking

## Features

- Create todos with text and deadline (min 10 minutes)
- Edit pending todos
- Complete todos (auto-marked Done or Defaulted based on deadline)
- Reset completed/defaulted todos (V2)
- Track completed todo count per user (V2)
- UUPS upgradeable pattern

## Usage

```shell
forge install
forge build
forge test
```

## Upgrade

Deploy V1, then upgrade to V2 using OpenZeppelin upgrades plugin.
