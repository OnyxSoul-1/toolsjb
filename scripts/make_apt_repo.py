#!/usr/bin/env python3
"""Build a simple Cydia/apt repository directory from .deb files.

Usage:
    python3 scripts/make_apt_repo.py <debs_dir> <output_dir>

Creates in <output_dir>:
    debs/*.deb      copies of the input packages
    Packages        dpkg status stanza for every .deb
    Packages.gz     gzipped Packages
    Release         apt Release file (with MD5/SHA1/SHA256 checksums)
    index.html      tiny landing page listing the packages

The output directory can then be published as-is (GitHub Pages serves it
and Cydia can add the page URL as a source).
"""

import gzip
import hashlib
import os
import shutil
import subprocess
import sys
from email.utils import formatdate

# Fields copied from each package's control file, in output order.
CONTROL_FIELDS = [
    "Package",
    "Version",
    "Architecture",
    "Maintainer",
    "Depends",
    "Section",
    "Author",
    "Installed-Size",
]


def file_hashes(path):
    md5 = hashlib.md5()
    sha1 = hashlib.sha1()
    sha256 = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(8192), b""):
            md5.update(chunk)
            sha1.update(chunk)
            sha256.update(chunk)
    return md5.hexdigest(), sha1.hexdigest(), sha256.hexdigest()


def deb_control_fields(deb_path):
    """Return the control fields of a .deb as a dict."""
    out = subprocess.check_output(["dpkg-deb", "-f", deb_path], text=True)
    fields = {}
    current = None
    for line in out.splitlines():
        if line[:1] in (" ", "\t") and current is not None:
            fields[current] += "\n" + line[1:]
        elif ":" in line:
            key, value = line.split(":", 1)
            current = key.strip()
            fields[current] = value.strip()
    return fields


def packages_stanza(deb_path, filename):
    fields = deb_control_fields(deb_path)
    lines = []
    for key in CONTROL_FIELDS:
        if key in fields:
            lines.append("{}: {}".format(key, fields[key]))
    # Description needs continuation lines prefixed with a space.
    if "Description" in fields:
        desc_lines = fields["Description"].split("\n")
        lines.append("Description: {}".format(desc_lines[0]))
        for extra in desc_lines[1:]:
            lines.append(" " + extra if extra else " .")
    md5, sha1, sha256 = file_hashes(deb_path)
    lines.append("Filename: {}".format(filename))
    lines.append("Size: {}".format(os.path.getsize(deb_path)))
    lines.append("MD5sum: {}".format(md5))
    lines.append("SHA1: {}".format(sha1))
    lines.append("SHA256: {}".format(sha256))
    return "\n".join(lines) + "\n\n"


def write_release(outdir, filenames):
    entries = {}
    for name in filenames:
        path = os.path.join(outdir, name)
        entries[name] = (os.path.getsize(path), file_hashes(path))

    lines = [
        "Origin: toolsjb",
        "Label: toolsjb",
        "Suite: stable",
        "Codename: stable",
        "Architectures: iphoneos-arm",
        "Components: main",
        "Description: toolsjb - legacy iOS 9 tweaks (LegacyHTML, HideMyApps, DarkMode)",
        "Date: {}".format(formatdate(usegmt=True)),
    ]
    for title, idx in (("MD5Sum", 0), ("SHA1", 1), ("SHA256", 2)):
        lines.append("{}:".format(title))
        for name in filenames:
            size, hashes = entries[name]
            lines.append(" {} {} {}".format(hashes[idx], size, name))
    with open(os.path.join(outdir, "Release"), "w") as fh:
        fh.write("\n".join(lines) + "\n")


def write_index(outdir, package_names):
    items = "\n".join(
        '    <li><a href="debs/{0}">{0}</a></li>'.format(name)
        for name in package_names
    )
    html = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>toolsjb - Cydia repo</title>
</head>
<body>
<h1>toolsjb</h1>
<p>Legacy iOS 9 (32-bit) tweaks: LegacyHTML, HideMyApps and DarkMode.</p>
<p>Add this page's URL as a source in Cydia (Sources &rarr; Edit &rarr; Add).</p>
<ul>
{items}
</ul>
</body>
</html>
""".format(items=items)
    with open(os.path.join(outdir, "index.html"), "w") as fh:
        fh.write(html)


def main(argv):
    if len(argv) != 3:
        sys.stderr.write("usage: make_apt_repo.py <debs_dir> <output_dir>\n")
        return 2
    debs_dir, outdir = argv[1], argv[2]

    deb_names = sorted(
        name for name in os.listdir(debs_dir) if name.endswith(".deb")
    )
    if not deb_names:
        sys.stderr.write("error: no .deb files found in {}\n".format(debs_dir))
        return 1

    repo_debs = os.path.join(outdir, "debs")
    os.makedirs(repo_debs, exist_ok=True)

    stanzas = []
    for name in deb_names:
        src = os.path.join(debs_dir, name)
        dst = os.path.join(repo_debs, name)
        shutil.copyfile(src, dst)
        stanzas.append(packages_stanza(dst, "debs/" + name))

    packages_text = "".join(stanzas)
    packages_path = os.path.join(outdir, "Packages")
    with open(packages_path, "w") as fh:
        fh.write(packages_text)

    packages_gz_path = os.path.join(outdir, "Packages.gz")
    with open(packages_gz_path, "wb") as raw:
        with gzip.GzipFile(
            filename="", mode="wb", fileobj=raw, mtime=0
        ) as gz:
            gz.write(packages_text.encode("utf-8"))

    write_release(outdir, ["Packages", "Packages.gz"])
    write_index(outdir, deb_names)

    print("apt repo written to {} ({} package(s))".format(outdir, len(deb_names)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
