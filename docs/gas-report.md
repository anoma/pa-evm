| src/ProtocolAdapter.sol:ProtocolAdapter Contract |                 |        |        |        |         |
|--------------------------------------------------|-----------------|--------|--------|--------|---------|
| Deployment Cost                                  | Deployment Size |        |        |        |         |
|                                          3320625 |           15611 |        |        |        |         |
|                                                  |                 |        |        |        |         |
| Function Name                                    | Min             | Avg    | Median | Max    | # Calls |
| EMPTY_KIND_TREE_ROOT                             |             285 |    285 |    285 |    285 |      10 |
| RISC_ZERO_VERIFIER_ROUTER                        |             357 |    357 |    357 |    357 |       1 |
| RISC_ZERO_VERIFIER_SELECTOR                      |             668 |    668 |    668 |    668 |       6 |
| UPGRADE_INTERFACE_VERSION                        |             818 |    818 |    818 |    818 |       3 |
| VERSION                                          |            1055 |   1055 |   1055 |   1055 |       2 |
| commitmentCount                                  |            2699 |   2699 |   2699 |   2699 |       7 |
| denyLogicRefs                                    |             434 |  29265 |  26998 |  53410 |      13 |
| execute                                          |             662 | 164424 | 183623 | 420617 |      55 |
| getImplementation                                |             617 |   1017 |    617 |   2617 |       5 |
| getKindTreeRoot                                  |            2831 |   2831 |   2831 |   2831 |       5 |
| initialize                                       |            3032 | 150619 | 152876 | 152876 |     124 |
| isLogicRefDenied                                 |            2423 |   2426 |   2423 |   2430 |      13 |
| isNullifierContained                             |            2755 |   2755 |   2755 |   2755 |       6 |
| latestCommitmentTreeRoot                         |            4808 |   6634 |   7981 |   9037 |      11 |
| owner                                            |            2548 |   2548 |   2548 |   2548 |      31 |
| pause                                            |             507 |  20720 |  26172 |  26172 |      14 |
| paused                                           |            2378 |   2378 |   2378 |   2378 |       6 |
| proxiableUUID                                    |             268 |    268 |    268 |    268 |       4 |
| riscZeroVerifierPaused                           |            5505 |  10224 |  10951 |  10951 |      15 |
| setKindTreeRoot                                  |             536 |   6400 |   9051 |   9051 |      11 |
| unpause                                          |             309 |   5094 |   5660 |   8747 |       4 |
| upgradeToAndCall                                 |             997 |   8178 |   3531 |  24267 |       7 |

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

