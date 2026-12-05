// SPDX-License-Identifier: GPL-3.0-or-later

import Graphene from 'gi://Graphene';
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {WindowPreview} from 'resource:///org/gnome/shell/ui/windowPreview.js';
import {Workspace, WorkspaceLayout} from 'resource:///org/gnome/shell/ui/workspace.js';

import {clearedBottom, unscaleStageY} from './geometry.js';

// Stage Y of a container-local Y, as if the (inactive) workspace were not
// scaled down. The Shell measures the free space below the windows from the
// scaled position, so the layout of a workspace depends on whether it was
// focused or a peeking neighbour when it was first laid out.
function unscaledStageY(container, localY) {
    const p = container.apply_transform_to_point(new Graphene.Point3D({y: localY}));

    let workspace = container;
    while (workspace && !(workspace instanceof Workspace))
        workspace = workspace.get_parent();

    if (!workspace)
        return p.y;

    const [, top] = workspace.get_transformed_position();
    return unscaleStageY(p.y, workspace.scale_y, top, workspace.pivot_point.y, workspace.height);
}

// The overrides below replace prototype methods, so `this` is the Shell object
// the method is called on (a WindowPreview or a WorkspaceLayout).
/* eslint-disable no-invalid-this */
export default class OverviewTitleClearance extends Extension {
    enable() {
        this._injections = new InjectionManager();

        // Reserve the dash height so the title stays above the dash.
        this._injections.overrideMethod(WindowPreview.prototype, 'overlapHeights',
            original => function (...args) {
                const [top, bottom] = original.call(this, ...args);
                const dash = Main.overview.dash;
                return [top, bottom + (dash?.visible ? dash.height : 0)];
            });

        // Recompute the bottom padding from the unscaled workspace position.
        this._injections.overrideMethod(WorkspaceLayout.prototype, '_adjustSpacingAndPadding',
            original => function (rowSpacing, colSpacing, containerBox) {
                const y2 = containerBox?.y2;
                const result = original.call(this, rowSpacing, colSpacing, containerBox);

                const window = this._sortedWindows[0];
                if (!containerBox || !window || !this._container)
                    return result;

                const [top, bottom] = window.chromeHeights();
                const [left, right] = window.chromeWidths();
                const oversize = Math.max(top, bottom, left, right);
                const [, bottomOverlap] = window.overlapHeights();

                const monitor = Main.layoutManager.monitors[this._monitorIndex];
                const free = (monitor.y + monitor.height) -
                    unscaledStageY(this._container, y2);

                containerBox.y2 = clearedBottom(y2, free, bottomOverlap, oversize);

                return result;
            });
    }

    disable() {
        this._injections?.clear();
        this._injections = null;
    }
}
