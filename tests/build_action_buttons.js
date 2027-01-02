// Pack the Dragonflight 10.1 UIPanelButton textures for the 1.12 client.
// Run with Node from the addon checkout. Only the finished atlas ships.
const fs = require("fs");
const path = require("path");
const os = require("os");
const {execFileSync} = require("child_process");
const addon = path.resolve(__dirname, "..");
const root = path.resolve(addon, "../../..");
const source = path.join(root, "_references/dragonflight_ui/_wtl_extract/interface/buttons");
// --original preserves all four 10.1 states, including the native shadows.
const original = process.argv.includes("--original");
const out = path.join(addon, "media/tex/panels/df", original ? "action_buttons_original.tga" : "action_buttons.tga");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "dfui-buttons-"));
const atlas = Buffer.alloc(18 + 128 * 128 * 4);
const states = ["up", "down", "disabled", "highlight"];
const offset = (x, y) => 18 + 4 * (y * 128 + x);
try {
    if (original) console.log("temp", tmp);
    for (const [row, state] of states.entries()) {
        const file = path.join(tmp, state + ".tga");
        execFileSync(path.join(root, "_tools/blp_to_tga.exe"),
            [path.join(source, "ui-panel-button-" + state + ".blp"), file]);
        const src = fs.readFileSync(file);
        if (src[2] !== 2 || src.readUInt16LE(12) !== 128 || src.readUInt16LE(14) !== 32 ||
            src[16] !== 32 || src[17] !== 40 || src.length !== offset(0, 32)) throw Error(state);
        if (!row) {
            src.copy(atlas, 0, 0, 18);
            atlas.writeUInt16LE(128, 14);
        }
        const dst = offset(0, row * 32);
        if (original) {
            src.copy(atlas, dst, 18);
            continue;
        }
        // Leave the unused rows transparent even in the opaque additive source.
        // Otherwise wrapping at v=0 can sample black from the last atlas row.
        src.copy(atlas, dst, 18, offset(0, 22));
        if (state === "highlight") continue; // additive, black contributes zero
        let shadows = 0;
        for (let y = 0; y < 22; y++) for (let x = 0; x < 80; x++) {
            const i = offset(x, y);
            const j = dst + i - 18;
            if (src[i + 3] !== 255) {
                // The two partial alpha levels encode the outer drop shadow.
                if (src[i + 3]) shadows++;
                atlas[j + 3] = 0;
                // Extend edge RGB into the transparent gutter for bilinear filtering.
                for (const delta of [-512, 512, -4, 4, -516, -508, 508, 516]) {
                    if (src[i + delta + 3] === 255) {
                        src.copy(atlas, j, i + delta, i + delta + 3);
                        break;
                    }
                }
            } else if (Math.max(src[i], src[i+1], src[i+2]) < 20) {
                // Retain the recessed seam and the pressed offset without solid black.
                const gray = state === "disabled";
                atlas[j] = atlas[j+1] = gray ? 24 : 12;
                atlas[j+2] = gray ? 24 : 36;
            }
        }
        if (shadows !== 194) throw Error("Unexpected shadow mask: " + state);
    }
    fs.writeFileSync(out, atlas);
} finally {
    for (const name of states) fs.rmSync(path.join(tmp, name + ".tga"), {force:true});
    fs.rmdirSync(tmp);
}
