#!/usr/bin/env python3
"""Scan all 17 greenfield showcase apps and 15 brownfield validation repos
to measure module/config counts, //@ annotation usage, and Swift feature footprint."""
import glob, json, os, re, sys

VAL_DIR = os.path.dirname(os.path.abspath(__file__))
SHOWCASE_ROOT = os.path.dirname(VAL_DIR)

GREENFIELD = [
    "quota-lemmaswift", "sayings-lemmaswift", "crdt-lemmaswift", "rope-lemmaswift",
    "policy-lemmaswift", "raft-lemmaswift", "ledger-lemmaswift", "compiler-lemmaswift",
    "wire-lemmaswift", "sat-lemmaswift", "regex-lemmaswift", "rbtree-lemmaswift",
    "vault-lemmaswift", "sheet-lemmaswift", "decido-lemmaswift", "talktimer-lemmaswift",
    "kitchenscale-lemmaswift",
]

def parse_toml_modules(toml_path):
    txt = open(toml_path, encoding="utf-8", errors="replace").read()
    # Split by [[modules]]
    blocks = re.split(r"^\[\[modules\]\]\s*$", txt, flags=re.M)[1:]
    base = os.path.dirname(toml_path)
    modules = []
    for b in blocks:
        name = (re.findall(r'^\s*name\s*=\s*"([^"]+)"', b, re.M) or ["?"])[0]
        src_root = (re.findall(r'^\s*sourceRoot\s*=\s*"([^"]+)"', b, re.M) or ["."])[0]
        im = (re.findall(r'^\s*integerModel\s*=\s*"([^"]+)"', b, re.M) or ["default(swiftChecked)"])[0]
        tp = (re.findall(r'^\s*textProfile\s*=\s*"([^"]+)"', b, re.M) or ["default(asciiNoCR)"])[0]
        has_stubs = bool(re.search(r"^\s*stubModules\s*=", b, re.M))
        has_proof_files = bool(re.search(r"^\s*proofFiles\s*=", b, re.M))
        has_comp_sources = bool(re.search(r"^\s*compilationSources\s*=", b, re.M))
        # Collect selected sources
        m_sources = re.search(r"^\s*sources\s*=\s*\[(.*?)\]", b, re.M | re.S)
        files = []
        root_dir = os.path.normpath(os.path.join(base, src_root))
        if m_sources:
            rels = re.findall(r'"([^"]+\.swift)"', m_sources.group(1))
            for r in rels:
                p = os.path.normpath(os.path.join(root_dir, r))
                if os.path.isfile(p):
                    files.append(p)
        else:
            files = sorted(glob.glob(os.path.join(root_dir, "**", "*.swift"), recursive=True))
        modules.append({
            "name": name, "integerModel": im, "textProfile": tp,
            "hasStubs": has_stubs, "hasProofFiles": has_proof_files,
            "hasCompSources": has_comp_sources, "files": files,
        })
    return modules

FEATURE_PATTERNS = [
    ("extern", r"//@\s*extern\b(?!\s+opaque)"),
    ("extern_opaque", r"//@\s*extern\s+opaque\b"),
    ("assume", r"//@\s*assume\b(?!_final)"),
    ("assume_final", r"//@\s*assume_final\b"),
    ("pure", r"//@\s*pure\b"),
    ("opaque_fn", r"//@\s*opaque\b"),
    ("ghost", r"//@\s*ghost\b"),
    ("decreases", r"//@\s*decreases\b"),
    ("old", r"\\old\("),
    ("for_index", r"\\index\b"),
    ("Data", r"\bData\b"),
    ("UUID", r"\bUUID\b"),
    ("UInt8", r"\bUInt8\b"),
    ("FixedInts", r"\b(UInt16|UInt32|UInt64|Int32|Int64|UInt)\b"),
    ("Bitwise", r"(<<|>>|\s&\s|\s\|\s|\s\^\s|&=|\|=|\^=|bigEndian|bitPattern:)"),
    ("StringIndex/Radix", r"(String\.Index|\bSubstring\b|\bradix:|index\(.*offsetBy:)"),
    ("Character", r"\bCharacter\b"),
    ("ArraySlice", r"\bArraySlice\b"),
    ("Set", r"\bSet<"),
    ("Dictionary", r"(\bDictionary<|\[[^\[\]\n]+:\s*[^\[\]\n]+\])"),
    ("Range", r"(\bRange<|\bClosedRange<|\.\.<|\.\.\.)"),
    ("typed_throws", r"\bthrows\([^)]+\)"),
    ("untyped_throws", r"\bthrows\b(?!\()"),
    ("mutating", r"\bmutating\s+func\b"),
    ("random", r"\.random\(in:"),
    ("class", r"\bclass\s+[A-Z]"),
]

def analyze_project(kind, name, toml_path):
    modules = parse_toml_modules(toml_path)
    all_files = sorted(set(f for m in modules for f in m["files"]))
    code = "\n".join(open(f, encoding="utf-8", errors="replace").read() for f in all_files)
    verified_decls = len(re.findall(r"//@\s*verify\b", code))
    feats = set()
    for fname, pat in FEATURE_PATTERNS:
        if re.search(pat, code):
            feats.add(fname)
    if any(m["hasStubs"] for m in modules):
        feats.add("stubModules")
    if any(m["hasProofFiles"] for m in modules):
        feats.add("proofFiles")
    if any(m["hasCompSources"] for m in modules):
        feats.add("compilationSources")
    int_models = sorted(set(m["integerModel"] for m in modules))
    text_profiles = sorted(set(m["textProfile"] for m in modules))
    return {
        "kind": kind,
        "name": name,
        "modules": len(modules),
        "verifiedFiles": len(all_files),
        "verifiedDecls": verified_decls,
        "integerModels": int_models,
        "textProfiles": text_profiles,
        "features": sorted(feats),
    }

def main():
    results = []
    for name in GREENFIELD:
        toml = os.path.join(SHOWCASE_ROOT, name, "lemmaswift.toml")
        if os.path.isfile(toml):
            results.append(analyze_project("showcase", name, toml))
    manifest = json.load(open(os.path.join(VAL_DIR, "manifest.json")))
    for r in manifest["repos"]:
        real = os.path.realpath(os.path.join(VAL_DIR, "repos", r["name"]))
        toml = os.path.join(real, r["configPath"])
        if os.path.isfile(toml):
            results.append(analyze_project("brownfield", r["name"], toml))

    # Print feature frequency summary split by showcase vs brownfield
    all_feat_names = [f for f, _ in FEATURE_PATTERNS] + ["stubModules", "proofFiles", "compilationSources"]
    print(f"Analyzed {len(results)} projects ({sum(1 for r in results if r['kind']=='showcase')} showcase, {sum(1 for r in results if r['kind']=='brownfield')} brownfield)\n")
    print(f"{'FEATURE':22s} | {'SHOWCASE (17)':13s} | {'BROWNFIELD (15)':15s} | {'TOTAL (32)':10s}")
    print("-" * 70)
    for feat in all_feat_names:
        sc = sum(1 for r in results if r["kind"] == "showcase" and feat in r["features"])
        bf = sum(1 for r in results if r["kind"] == "brownfield" and feat in r["features"])
        print(f"{feat:22s} | {sc:13d} | {bf:15d} | {sc+bf:10d}")
    print("\nText profiles:")
    for tp in ["opaque", "asciiNoCR", "default(asciiNoCR)"]:
        sc = sum(1 for r in results if r["kind"] == "showcase" and tp in r["textProfiles"])
        bf = sum(1 for r in results if r["kind"] == "brownfield" and tp in r["textProfiles"])
        print(f"  {tp:20s} | showcase={sc:2d} | brownfield={bf:2d}")
    print("\nInteger models:")
    for im in ["swiftChecked", "mathematical", "default(swiftChecked)"]:
        sc = sum(1 for r in results if r["kind"] == "showcase" and im in r["integerModels"])
        bf = sum(1 for r in results if r["kind"] == "brownfield" and im in r["integerModels"])
        print(f"  {im:20s} | showcase={sc:2d} | brownfield={bf:2d}")

    out_json = os.path.join(VAL_DIR, "logs", "footprint.json")
    os.makedirs(os.path.dirname(out_json), exist_ok=True)
    json.dump(results, open(out_json, "w"), indent=2)

if __name__ == "__main__":
    main()
