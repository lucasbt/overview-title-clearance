// Evaluated inside GNOME Shell (unsafe mode). For every window preview in the
// Overview it returns where the title caption is placed, and the top of the dash.
//
// The caption is hidden until the pointer or keyboard focus is on it (and stays
// hidden in a headless session), so its position is derived the same way
// windowPreview.js (Shell 51) positions it: the bottom of the window area, plus
// the part of the icon that hangs below it, plus ICON_TITLE_SPACING, plus the
// caption height.
(function () {
    const ICON_SIZE = 64;
    const ICON_OVERLAP = 0.7;
    const ICON_TITLE_SPACING = 6;

    // The Eval scope has no St; the headless test monitor uses scale 1.
    const scaleFactor = Main.layoutManager.primaryMonitor.geometry_scale;
    const [, dashTop] = Main.overview.dash.get_transformed_position();
    const out = [];

    const walk = actor => {
        if (actor._title && actor.metaWindow &&
            typeof actor.overlapHeights === 'function') {
            const container = actor.get_children().find(c => c.layout_manager &&
                c.layout_manager.bounding_box);
            const e = container.get_transformed_extents();
            const [, titleHeight] = actor._title.get_preferred_height(-1);
            const titleBottom = e.get_y() + e.get_height() +
                scaleFactor * (ICON_SIZE * (1 - ICON_OVERLAP) + ICON_TITLE_SPACING) +
                titleHeight;
            out.push({
                ws: actor.metaWindow.get_workspace().index(),
                titleBottom: Math.round(titleBottom),
                dashTop: Math.round(dashTop),
            });
        }
        actor.get_children().forEach(walk);
    };
    walk(Main.layoutManager.overviewGroup);
    return JSON.stringify(out);
})();
