import fs from "node:fs";
import vm from "node:vm";

export function loadQmlLibrary(path, names) {
    const source = fs.readFileSync(path, "utf8").replace(/^\s*\.pragma\s+library\s*$/m, "");
    const context = {};
    vm.createContext(context);
    vm.runInContext(source, context, { filename: path });
    const out = {};
    for (const name of names) {
        if (typeof context[name] !== "function")
            throw new Error(`Missing function ${name} in ${path}`);
        out[name] = context[name];
    }
    return out;
}
