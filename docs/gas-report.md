| dependencies/anoma-pa-evm-2.0.0/src/ProtocolAdapter.sol:ProtocolAdapter Contract |                 |        |        |        |         |
|----------------------------------------------------------------------------------|-----------------|--------|--------|--------|---------|
| Deployment Cost                                                                  | Deployment Size |        |        |        |         |
|                                                                          3320625 |           15611 |        |        |        |         |
|                                                                                  |                 |        |        |        |         |
| Function Name                                                                    | Min             | Avg    | Median | Max    | # Calls |
| UPGRADE_INTERFACE_VERSION                                                        |             818 |    818 |    818 |    818 |       1 |
| commitmentCount                                                                  |            2699 |   2699 |   2699 |   2699 |       1 |
| denyLogicRefs                                                                    |           26982 |  26982 |  26982 |  26982 |       1 |
| execute                                                                          |          195544 | 195544 | 195544 | 195544 |       1 |
| initialize                                                                       |          152876 | 152876 | 152876 | 152876 |       1 |
| latestCommitmentTreeRoot                                                         |            7981 |   7981 |   7981 |   7981 |       1 |
| pause                                                                            |           26172 |  26172 |  26172 |  26172 |       1 |
| setKindTreeRoot                                                                  |            9051 |   9051 |   9051 |   9051 |       1 |
| upgradeToAndCall                                                                 |           10853 |  10853 |  10853 |  10853 |       1 |

| src/ProtocolAdapter.sol:ProtocolAdapter Contract |                 |        |        |        |         |
|--------------------------------------------------|-----------------|--------|--------|--------|---------|
| Deployment Cost                                  | Deployment Size |        |        |        |         |
|                                          3348113 |           15938 |        |        |        |         |
|                                                  |                 |        |        |        |         |
| Function Name                                    | Min             | Avg    | Median | Max    | # Calls |
| ALLOWED_CALLER_1                                 |             203 |    203 |    203 |    203 |      57 |
| ALLOWED_CALLER_2                                 |             536 |    536 |    536 |    536 |       3 |
| EMPTY_KIND_TREE_ROOT                             |             307 |    307 |    307 |    307 |      10 |
| RISC_ZERO_VERIFIER_ROUTER                        |             379 |    379 |    379 |    379 |       1 |
| RISC_ZERO_VERIFIER_SELECTOR                      |             712 |    712 |    712 |    712 |       6 |
| UPGRADE_INTERFACE_VERSION                        |             862 |    862 |    862 |    862 |       2 |
| VERSION                                          |            1099 |   1099 |   1099 |   1099 |       2 |
| commitmentCount                                  |            2743 |   2743 |   2743 |   2743 |       6 |
| denyLogicRefs                                    |             434 |  29455 |  28122 |  53410 |      12 |
| execute                                          |             684 | 162220 | 183717 | 420715 |      57 |
| getImplementation                                |             661 |   1061 |    661 |   2661 |       5 |
| getKindTreeRoot                                  |            2875 |   2875 |   2875 |   2875 |       5 |
| initialize                                       |            3076 | 150733 | 152920 | 152920 |     128 |
| isLogicRefDenied                                 |            2423 |   2426 |   2423 |   2430 |      13 |
| isNullifierContained                             |            2799 |   2799 |   2799 |   2799 |       6 |
| latestCommitmentTreeRoot                         |            4886 |   6574 |   6469 |   9102 |      10 |
| owner                                            |            2570 |   2570 |   2570 |   2570 |      31 |
| pause                                            |             529 |  20322 |  26194 |  26194 |      13 |
| paused                                           |            2400 |   2400 |   2400 |   2400 |       6 |
| proxiableUUID                                    |             290 |    290 |    290 |    290 |       4 |
| riscZeroVerifierPaused                           |            5527 |  10246 |  10973 |  10973 |      15 |
| setKindTreeRoot                                  |             558 |   6157 |   8073 |   9073 |      10 |
| unpause                                          |             331 |   5116 |   5682 |   8769 |       4 |
| upgradeToAndCall                                 |            1019 |   7776 |   3575 |  24333 |       6 |

| src/examples/BlockTimeForwarder.sol:BlockTimeForwarder Contract |                 |     |        |     |         |
|-----------------------------------------------------------------|-----------------|-----|--------|-----|---------|
| Deployment Cost                                                 | Deployment Size |     |        |     |         |
|                                                          169807 |             569 |     |        |     |         |
|                                                                 |                 |     |        |     |         |
| Function Name                                                   | Min             | Avg | Median | Max | # Calls |
| forwardCall                                                     |             620 | 639 |    648 | 649 |       3 |

| test/mocks/CommitmentTree.m.sol:CommitmentTreeMock Contract |                 |       |        |       |         |
|-------------------------------------------------------------|-----------------|-------|--------|-------|---------|
| Deployment Cost                                             | Deployment Size |       |        |       |         |
|                                                      787633 |            3495 |       |        |       |         |
|                                                             |                 |       |        |       |         |
| Function Name                                               | Min             | Avg   | Median | Max   | # Calls |
| addCommitment                                               |           12415 | 34432 |  15155 | 96556 |      58 |
| addCommitmentTreeRoot                                       |            2482 | 19440 |  23680 | 23680 |       5 |
| commitmentCount                                             |            2355 |  2355 |   2355 |  2355 |      42 |
| commitmentTreeCapacity                                      |            2452 |  2452 |   2452 |  2452 |       1 |
| commitmentTreeDepth                                         |            2317 |  2317 |   2317 |  2317 |      36 |
| commitmentTreeEmptySubtreeRoots                             |            4971 | 14281 |  16286 | 18549 |      35 |
| commitmentTreeLeftSiblings                                  |            2576 | 11960 |  13891 | 16154 |      34 |
| initialize                                                  |            2522 | 86661 |  93677 | 93677 |      23 |
| isCommitmentTreeRootHistorical                              |            2498 |  2498 |   2498 |  2498 |       4 |
| latestCommitmentTreeRoot                                    |            4485 | 12798 |  12888 | 20263 |      45 |

| test/mocks/NullifierSet.m.sol:NullifierSetMock Contract |                 |       |        |       |         |
|---------------------------------------------------------|-----------------|-------|--------|-------|---------|
| Deployment Cost                                         | Deployment Size |       |        |       |         |
|                                                  290489 |            1189 |       |        |       |         |
|                                                         |                 |       |        |       |         |
| Function Name                                           | Min             | Avg   | Median | Max   | # Calls |
| addNullifier                                            |           23529 | 38652 |  43693 | 43693 |       4 |
| initialize                                              |            2519 | 18415 |  23650 | 23840 |       4 |
| isNullifierContained                                    |            2360 |  2360 |   2360 |  2360 |       3 |

