// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {Market} from "../../setup/Types.sol";
import {
    NoFreeLunchZ2EmptyInvariant,
    NoFreeLunchZ2FullUtilInvariant,
    NoFreeLunchZ2NearLltvInvariant,
    NoFreeLunchZ2HighRateInvariant
} from "./NoFreeLunchZ2.invariant.t.sol";

// L1 (liveness): from any state the Z2 handlers reach, every actor can fully exit once activation windows pass and
// borrowers hold the loan tokens to repay (see `_checkExit`). Run with `--match-test invariant_everyoneCanExit`.

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract ExitLivenessEmpty is NoFreeLunchZ2EmptyInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract ExitLivenessFull is NoFreeLunchZ2FullUtilInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract ExitLivenessNear is NoFreeLunchZ2NearLltvInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract ExitLivenessHigh is NoFreeLunchZ2HighRateInvariant {
    function invariant_everyoneCanExit() public {
        _checkExit();
    }
}

/// @notice Detector sanity: a planted freeze (an indefinite controller pause) must be reported, and the
///         unpaused seeded state must exit cleanly. Run with `--match-test test_detector`.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract ExitLivenessDetectorTest is NoFreeLunchZ2FullUtilInvariant {
    function test_detector_cleanStateExits() public {
        (bool ok,,,) = _exitAll();
        assertTrue(ok, "seeded state should exit");
    }

    function test_detector_catchesPlantedFreeze() public {
        Market storage m = protocol.markets[0];
        m.controller.grantRole(m.controller.PAUSER_ROLE(), address(this));
        m.controller.pauseFor(type(uint256).max);
        (bool ok, string memory step,,) = _exitAll();
        assertFalse(ok, "planted freeze not detected");
        assertEq(step, "accrueInterest");
    }
}
