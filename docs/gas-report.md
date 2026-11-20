| src/ProtocolAdapter.sol:ProtocolAdapter Contract |                 |        |        |        |         |
|--------------------------------------------------|-----------------|--------|--------|--------|---------|
| Deployment Cost                                  | Deployment Size |        |        |        |         |
|                                          3320625 |           15611 |        |        |        |         |
|                                                  |                 |        |        |        |         |
| Function Name                                    | Min             | Avg    | Median | Max    | # Calls |
| EMPTY_KIND_TREE_ROOT                             |             285 |    285 |    285 |    285 |      10 |
| RISC_ZERO_VERIFIER_ROUTER                        |             357 |    357 |    357 |    357 |       1 |
| RISC_ZERO_VERIFIER_SELECTOR                      |             668 |    668 |    668 |    668 |       6 |
| UPGRADE_INTERFACE_VERSION                        |             818 |    818 |    818 |    818 |       2 |
| VERSION                                          |            1055 |   1055 |   1055 |   1055 |       2 |
| commitmentCount                                  |            2699 |   2699 |   2699 |   2699 |       7 |
| denyLogicRefs                                    |             434 |  29455 |  28122 |  53410 |      12 |
| execute                                          |             662 | 165026 | 183589 | 420617 |      56 |
| getImplementation                                |             617 |    950 |    617 |   2617 |       6 |
| getKindTreeRoot                                  |            2831 |   2831 |   2831 |   2831 |       4 |
| initialize                                       |            3032 | 150600 | 152876 | 152876 |     123 |
| isLogicRefDenied                                 |            2423 |   2426 |   2426 |   2430 |      12 |
| isNullifierContained                             |            2755 |   2755 |   2755 |   2755 |      13 |
| latestCommitmentTreeRoot                         |            4808 |   7498 |   7981 |  13262 |      11 |
| migrateNullifierSet                              |             693 |    693 |    693 |    693 |       1 |
| owner                                            |            2548 |   2548 |   2548 |   2548 |      30 |
| pause                                            |             507 |  20300 |  26172 |  26172 |      13 |
| paused                                           |            2378 |   2378 |   2378 |   2378 |       6 |
| proxiableUUID                                    |             268 |    268 |    268 |    268 |       9 |
| riscZeroVerifierPaused                           |            5505 |  10224 |  10951 |  10951 |      15 |
| setKindTreeRoot                                  |             536 |   6135 |   8051 |   9051 |      10 |
| unpause                                          |             309 |   5094 |   5660 |   8747 |       4 |
| upgradeToAndCall                                 |             997 |   7736 |   3531 |  24267 |       6 |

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

