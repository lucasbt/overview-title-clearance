// SPDX-License-Identifier: GPL-3.0-or-later
//
// Same rules as GNOME Shell 51 (tools/eslint.config.js), minus the Shell-tree
// specific parts.

import {defineConfig} from 'eslint/config';
import gnome from 'eslint-config-gnome';

export default defineConfig([
    gnome.configs.recommended,
    gnome.configs.jsdoc,
    {
        ignores: ['node_modules', '*.zip'],
    }, {
        rules: {
            camelcase: ['error', {
                properties: 'never',
            }],
            'consistent-return': 'error',
            'eqeqeq': ['error', 'smart'],
            'key-spacing': ['error', {
                mode: 'minimum',
                beforeColon: false,
                afterColon: true,
            }],
            'prefer-arrow-callback': 'error',
            'prefer-const': ['error', {
                destructuring: 'all',
            }],
            'jsdoc/require-param-description': 'off',
            'jsdoc/require-jsdoc': ['error', {
                exemptEmptyFunctions: true,
                publicOnly: {
                    esm: true,
                },
            }],
        },
    }, {
        // Evaluated inside GNOME Shell, where these globals exist.
        files: ['tests/smoke/measure.js'],
        languageOptions: {
            globals: {
                Main: 'readonly',
                global: 'readonly',
            },
        },
    }, {
        files: ['tests/**'],
        rules: {
            'jsdoc/require-jsdoc': 'off',
        },
    },
]);
