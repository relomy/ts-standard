# Releasing and rolling out a version

1. Before tagging, add the version's entry at the top of
   [CHANGELOG.md](../CHANGELOG.md), with both subsections. Keep these headings
   exact, because the upgrade script parses them:

   ```md
   ## vX.Y.Z

   What the version adds.

   ### By hand

   What a consumer must change: hooks, workflows, config, peer tool versions.
   Mark optional steps as optional. Write "None." if there is nothing.

   ### Expected findings

   New findings to expect. Write "None." or "Not measured." if that is true.
   ```

   The entry is read outside this repo, so use full URLs in its links.

2. Merge once smoke CI is green.
3. The owner makes an annotated tag on the merged commit and pushes it:

   ```sh
   git tag -a vX.Y.Z -m "vX.Y.Z: <summary>"
   git push origin vX.Y.Z
   ```

4. Run the operator's `standards-upgrade` script and read its dry run. Then run
   it with `--file` to open an upgrade issue in each repo that is behind.
5. Upgrade each consumer from its issue, following that repo's own
   instructions.
