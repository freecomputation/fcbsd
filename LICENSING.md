# FCBSD licensing policy

## Original work

The default license for original FCBSD code is the GNU Affero General Public License, version 3 only. The full text is in [LICENSE](LICENSE). Use the following identifier in new source files, with the appropriate comment syntax.

```
SPDX-License-Identifier: AGPL-3.0-only
```

Contributors retain their copyrights. Submit only work you have the right to license under the stated terms.

## Upstream code and patches

The repository license does not replace the terms on NetBSD source, third-party libraries, packages, or firmware. Check the license of each component and any file-specific exceptions. See [NetBSD's redistribution guidance](https://www.netbsd.org/about/redistribution.html).

- Preserve upstream copyright notices, license texts, attribution requirements, and disclaimers.
- Record the source URL, revision, license, and local changes for each import. Identify generated or adapted code and document its provenance.
- For modifications to upstream files, retain the original headers and document which terms apply to the changes. Check compatibility before combining code into a single program.
- Review firmware redistribution rights separately before including firmware in an image.

## Before distributing a build

Inventory the exact components shipped. Include required notices and license texts, and provide the corresponding source and build materials required by each applicable license. For modified AGPL programs that support remote network interaction, review the source offer requirements in section 13 of the [license](LICENSE).

If a component's origin, licensing, or compatibility is unclear, leave it out of the build until the question is resolved.
