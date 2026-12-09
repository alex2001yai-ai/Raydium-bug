// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {Market} from "../../../setup/Types.sol";
import {
    NoFreeLunchZ2EmptyInvariant,
    NoFreeLunchZ2FullUtilInvariant,
    NoFreeLunchZ2NearLltvInvariant,
    NoFreeLunchZ2HighRateInvariant
} from "../NoFreeLunchZ2.invariant.t.sol";

// L1 (liveness): from any state the Z2 handlers reach, every actor can fully exit once activation windows pass and
// borrowers hold the loan tokens to repay (see `_checkExit`). Run with `--match-test invariant_everyoneCanExit`.

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 1000
/// forge-config: default.invariant.depth = 300
contract ExitLivenessDeepEmpty is NoFreeLunchZ2EmptyInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 1000
/// forge-config: default.invariant.depth = 300
contract ExitLivenessDeepFull is NoFreeLunchZ2FullUtilInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 1000
/// forge-config: default.invariant.depth = 300
contract ExitLivenessDeepNear is NoFreeLunchZ2NearLltvInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 1000
/// forge-config: default.invariant.depth = 300
contract ExitLivenessDeepHigh is NoFreeLunchZ2HighRateInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}
