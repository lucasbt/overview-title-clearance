// SPDX-License-Identifier: GPL-3.0-or-later

import assert from 'node:assert/strict';
import {describe, it} from 'node:test';

import {clearedBottom, unscaleStageY} from '../../geometry.js';

// Simulates how the Shell transforms a point of a workspace actor that is
// scaled around its pivot.
function transform(y, scale, top, pivotY, height) {
    const pivot = top + pivotY * height;
    return pivot + scale * (y - pivot);
}

describe('unscaleStageY', () => {
    it('returns the input when the workspace is not scaled', () => {
        assert.equal(unscaleStageY(921, 1, 140, 0.5, 800), 921);
        assert.equal(unscaleStageY(921, undefined, 140, 0.5, 800), 921);
        assert.equal(unscaleStageY(921, 0, 140, 0.5, 800), 921);
    });

    it('treats a scale within rounding error of 1 as unscaled', () => {
        assert.equal(unscaleStageY(921, 1.00001, 140, 0.5, 800), 921);
    });

    it('recovers the unscaled position for any scale and pivot', () => {
        const top = 140;
        const height = 800;
        for (const scale of [0.5, 0.8, 0.95, 1.2]) {
            for (const pivotY of [0, 0.5, 1]) {
                for (const y of [150, 500, 921, 1000]) {
                    const scaled = transform(y, scale, top, pivotY, height);
                    // The actor's own transformed top moves with the scale.
                    const scaledTop = transform(top, scale, top, pivotY, height);
                    const got = unscaleStageY(scaled, scale, scaledTop, pivotY, height);
                    assert.ok(Math.abs(got - y) < 1e-6,
                        `scale=${scale} pivot=${pivotY} y=${y} got=${got}`);
                }
            }
        }
    });

    it('gives the same result for a focused and a neighbouring workspace', () => {
        // This is the bug the extension fixes: the layout must not depend on
        // whether the workspace is scaled when it is laid out.
        const top = 140;
        const height = 800;
        const y = 921;
        const focused = unscaleStageY(y, 1, top, 0.5, height);
        const scaled = transform(y, 0.95, top, 0.5, height);
        const scaledTop = transform(top, 0.95, top, 0.5, height);
        const neighbour = unscaleStageY(scaled, 0.95, scaledTop, 0.5, height);
        assert.ok(Math.abs(focused - neighbour) < 1e-6);
    });
});

describe('clearedBottom', () => {
    it('keeps the edge when the title fits in the free space', () => {
        assert.equal(clearedBottom(781, 158, 100, 26), 781);
    });

    it('keeps the edge when the title exactly fits', () => {
        assert.equal(clearedBottom(781, 126, 100, 26), 781);
    });

    it('shrinks by the part that does not fit', () => {
        // Values taken from a real session: overlap 154, oversize 26, free 158.
        assert.equal(clearedBottom(781, 158, 154, 26), 759);
    });

    it('never moves the edge down', () => {
        assert.ok(clearedBottom(781, 10_000, 154, 26) <= 781);
    });

    it('shrinks more when there is less free space', () => {
        assert.ok(clearedBottom(900, 50, 154, 26) < clearedBottom(900, 158, 154, 26));
    });
});
