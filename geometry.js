// SPDX-License-Identifier: GPL-3.0-or-later

// Pure geometry helpers. No imports, so they can be unit-tested without a
// running GNOME Shell.

/**
 * Undo the scale GNOME Shell applies to inactive workspaces.
 *
 * The Shell scales a workspace around its pivot. `transformedY` is a Y
 * coordinate already transformed to the stage; this returns where it would be
 * if the workspace were not scaled.
 *
 * @param {number} transformedY - Y on the stage, scale included
 * @param {number} scale - vertical scale of the workspace actor
 * @param {number} top - transformed (scaled) top of the workspace actor
 * @param {number} pivotY - pivot point as a fraction of the actor height
 * @param {number} height - unscaled height of the workspace actor
 * @returns {number}
 */
export function unscaleStageY(transformedY, scale, top, pivotY, height) {
    if (!scale || Math.abs(scale - 1) < 1e-4)
        return transformedY;

    const pivot = top + scale * pivotY * height;
    return pivot + (transformedY - pivot) / scale;
}

/**
 * Bottom edge of the window area after reserving room for the title.
 *
 * Same rule as GNOME Shell: shrink only when the title and chrome do not fit in
 * the free space below the area.
 *
 * @param {number} y2 - bottom edge of the window area
 * @param {number} freeSpace - space between that edge and the monitor bottom
 * @param {number} bottomOverlap - space the title needs below the windows
 * @param {number} oversize - extra chrome around the window preview
 * @returns {number}
 */
export function clearedBottom(y2, freeSpace, bottomOverlap, oversize) {
    const excess = bottomOverlap + oversize - freeSpace;
    return excess > 0 ? y2 - excess : y2;
}
