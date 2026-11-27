package dev.jonec.bitwig.trackheight;

import bitwig.obf.aCZ;
import bitwig.obf.dLl;
import bitwig.obf.dom;
import bitwig.obf.dty;
import bitwig.obf.dwe;
import bitwig.obf.dwF;
import bitwig.obf.eqv;
import com.bitwig.base.geom.Dr3;

public final class TrackHeightWheel {
    private static final eqv SHIFT = eqv.Gef(1);

    // Resolve the native wheel target using the original working modifier combination.
    private static final eqv ALT_SHIFT = eqv.Gef(1 | 8);

    private TrackHeightWheel() {}

    public static dty lookupRegular(dwe window, double x, double y, Dr3 axis, eqv modifiers) {
        if (axis == Dr3.Gef && SHIFT.equals(modifiers)) {
            dty candidate = window.sCA(x, y, axis, ALT_SHIFT);
            if (canResize(candidate)) {
                return candidate;
            }
        }
        return window.sCA(x, y, axis, modifiers);
    }

    public static dty lookupPrecise(dwe window, double x, double y, Dr3 axis, eqv modifiers) {
        if (axis == Dr3.Gef && SHIFT.equals(modifiers)) {
            dty candidate = window.MgQ(x, y, axis, ALT_SHIFT);
            if (canResize(candidate)) {
                return candidate;
            }
        }
        return window.MgQ(x, y, axis, modifiers);
    }

    private static boolean canResize(dty candidate) {
        dwF widget = candidate == null ? null : candidate.jR_();
        return widget != null && widget.MgQ(aCZ.Bqr) != null && widget.MgQ(aCZ.Tsf) != null;
    }

    public static void route(dty handler, dLl event) {
        int rotation = event.beI();
        if (rotation != 0 && event.iFu() == Dr3.Gef && SHIFT.equals(event.ymo())) {
            dom resize = rotation < 0 ? aCZ.Bqr : aCZ.Tsf;
            dwF widget = handler.jR_();
            if (widget != null && widget.BBg(resize) != null) {
                return;
            }
        }
        handler.beI(event);
    }
}
