| dependencies/anoma-pa-evm-2.0.1/src/ProtocolAdapter.sol:ProtocolAdapter Contract |                 |        |        |        |         |
|----------------------------------------------------------------------------------|-----------------|--------|--------|--------|---------|
| Deployment Cost                                                                  | Deployment Size |        |        |        |         |
|                                                                          3348113 |           15938 |        |        |        |         |
|                                                                                  |                 |        |        |        |         |
| Function Name                                                                    | Min             | Avg    | Median | Max    | # Calls |
| UPGRADE_INTERFACE_VERSION                                                        |             862 |    862 |    862 |    862 |       1 |
| commitmentCount                                                                  |            2743 |   2743 |   2743 |   2743 |       1 |
| denyLogicRefs                                                                    |           26982 |  26982 |  26982 |  26982 |       1 |
| execute                                                                          |          195642 | 195642 | 195642 | 195642 |       1 |
| initialize                                                                       |          152920 | 152920 | 152920 | 152920 |       1 |
| latestCommitmentTreeRoot                                                         |            8052 |   8052 |   8052 |   8052 |       1 |
| pause                                                                            |           26194 |  26194 |  26194 |  26194 |       1 |
| setKindTreeRoot                                                                  |            9073 |   9073 |   9073 |   9073 |       1 |
| upgradeToAndCall                                                                 |           10875 |  10875 |  10875 |  10875 |       1 |

| src/ProtocolAdapter.sol:ProtocolAdapter Contract |                 |        |        |        |         |
|--------------------------------------------------|-----------------|--------|--------|--------|---------|
| Deployment Cost                                  | Deployment Size |        |        |        |         |
|                                          3278685 |           15417 |        |        |        |         |
|                                                  |                 |        |        |        |         |
| Function Name                                    | Min             | Avg    | Median | Max    | # Calls |
| EMPTY_KIND_TREE_ROOT                             |             307 |    307 |    307 |    307 |      10 |
| RISC_ZERO_VERIFIER_ROUTER                        |             379 |    379 |    379 |    379 |       1 |
| RISC_ZERO_VERIFIER_SELECTOR                      |             690 |    690 |    690 |    690 |       6 |
| UPGRADE_INTERFACE_VERSION                        |             840 |    840 |    840 |    840 |       2 |
| VERSION                                          |            1077 |   1077 |   1077 |   1077 |       2 |
| commitmentCount                                  |            2721 |   2721 |   2721 |   2721 |       6 |
| denyLogicRefs                                    |             434 |  29455 |  28122 |  53410 |      12 |
| execute                                          |             684 | 163882 | 183633 | 420665 |      54 |
| getImplementation                                |             639 |   1039 |    639 |   2639 |       5 |
| getKindTreeRoot                                  |            2853 |   2853 |   2853 |   2853 |       5 |
| initialize                                       |            3054 | 150682 | 152922 | 152922 |     125 |
| isLogicRefDenied                                 |            2423 |   2426 |   2423 |   2430 |      13 |
| isNullifierContained                             |            2777 |   2777 |   2777 |   2777 |       6 |
| latestCommitmentTreeRoot                         |            4864 |   6552 |   6447 |   9080 |      10 |
| owner                                            |            2570 |   2570 |   2570 |   2570 |      31 |
| pause                                            |             529 |  20322 |  26194 |  26194 |      13 |
| paused                                           |            2400 |   2400 |   2400 |   2400 |       6 |
| proxiableUUID                                    |             290 |    290 |    290 |    290 |       6 |
| requireActiveRiscZeroVerifier                    |            1829 |   8539 |  10829 |  10834 |      15 |
| riscZeroVerifierPaused                           |           10973 |  10973 |  10973 |  10973 |       5 |
| setKindTreeRoot                                  |             558 |   6157 |   8073 |   9073 |      10 |
| unpause                                          |             331 |   5116 |   5682 |   8769 |       4 |
| upgradeToAndCall                                 |            1019 |  12592 |  11135 |  24333 |       8 |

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

