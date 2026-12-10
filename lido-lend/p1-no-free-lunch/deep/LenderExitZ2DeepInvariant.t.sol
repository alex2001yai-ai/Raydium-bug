// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Market} from "../../../setup/Types.sol";
import {
    NoFreeLunchZ2EmptyInvariant,
    NoFreeLunchZ2FullUtilInvariant,
    NoFreeLunchZ2NearLltvInvariant,
    NoFreeLunchZ2HighRateInvariant
} from "../NoFreeLunchZ2.invariant.t.sol";

// L2 (borrower-independent lender exit), built on the L1 file layout.
// L1 (liveness): from any state the Z2 handlers reach, every actor can fully exit once activation windows pass and
// borrowers hold the loan tokens to repay (see `_checkExit`). Run with `--match-test invariant_lendersExitWithoutBorrowers`.

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 500
/// forge-config: default.invariant.depth = 300
contract LenderExitDeepEmpty is NoFreeLunchZ2EmptyInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 500
/// forge-config: default.invariant.depth = 300
contract LenderExitDeepFull is NoFreeLunchZ2FullUtilInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 500
/// forge-config: default.invariant.depth = 300
contract LenderExitDeepNear is NoFreeLunchZ2NearLltvInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 500
/// forge-config: default.invariant.depth = 300
contract LenderExitDeepHigh is NoFreeLunchZ2HighRateInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}
