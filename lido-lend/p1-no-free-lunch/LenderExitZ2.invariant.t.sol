// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity 0.8.36;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Market} from "../../setup/Types.sol";
import {
    NoFreeLunchZ2EmptyInvariant,
    NoFreeLunchZ2FullUtilInvariant,
    NoFreeLunchZ2NearLltvInvariant,
    NoFreeLunchZ2HighRateInvariant
} from "./NoFreeLunchZ2.invariant.t.sol";

// L2 (borrower-independent lender exit), built on the L1 file layout.
// L1 (liveness): from any state the Z2 handlers reach, every actor can fully exit once activation windows pass and
// borrowers hold the loan tokens to repay (see `_checkExit`). Run with `--match-test invariant_lendersExitWithoutBorrowers`.

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract LenderExitEmpty is NoFreeLunchZ2EmptyInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract LenderExitFull is NoFreeLunchZ2FullUtilInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract LenderExitNear is NoFreeLunchZ2NearLltvInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract LenderExitHigh is NoFreeLunchZ2HighRateInvariant {
    function invariant_lendersExitWithoutBorrowers() public {
        _checkLenderExit();
    }
}

/// @notice Detector sanity for L2: the seeded fully utilized state lets every lender exit with passive borrowers,
///         and a planted indefinite pause is reported. Run with `--match-test test_l2detector`.
/// forge-config: default.invariant.fail-on-revert = false
/// forge-config: default.invariant.runs = 64
/// forge-config: default.invariant.depth = 128
contract LenderExitDetectorTest is NoFreeLunchZ2FullUtilInvariant {
    function test_l2detector_seededStateExits() public {
        ExitOutcome memory o = _lenderExitAll();
        if (!o.ok) {
            emit log_named_address("who", o.who);
            emit log_named_string("why", o.why);
            emit log_named_uint("left", o.left);
            emit log_named_bytes("reason", o.reason);
        }
        assertTrue(o.ok, "seeded state: lenders should exit");
        assertEq(IERC20(address(protocol.markets[0].vault)).totalSupply() < 1e12, true, "vault not drained");
    }

    function test_l2detector_catchesPlantedFreeze() public {
        Market storage m = protocol.markets[0];
        m.controller.grantRole(m.controller.PAUSER_ROLE(), address(this));
        m.controller.pauseFor(type(uint256).max);
        ExitOutcome memory o = _lenderExitAll();
        assertFalse(o.ok, "planted freeze not detected");
    }
}
