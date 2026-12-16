pragma Singleton

import QtQuick
import Quickshell

// Small recursive-descent arithmetic evaluator for the launcher's "=" prefix.
Singleton {
    id: root

    function evaluate(expression: string): var {
        const source = String(expression ?? "").replace(/\s+/g, "");
        if (!source)
            return null;

        let pos = 0;

        function peek(): string {
            return source[pos] ?? "";
        }

        function parseExpression(): real {
            let value = parseTerm();
            while (pos < source.length && (source[pos] === "+" || source[pos] === "-")) {
                const op = source[pos++];
                const rhs = parseTerm();
                value = op === "+" ? value + rhs : value - rhs;
            }
            return value;
        }

        function parseTerm(): real {
            let value = parsePower();
            while (pos < source.length && (source[pos] === "*" || source[pos] === "/" || source[pos] === "%")) {
                const op = source[pos++];
                const rhs = parsePower();
                if (op === "*")
                    value *= rhs;
                else if (op === "/")
                    value /= rhs;
                else
                    value %= rhs;
            }
            return value;
        }

        function parsePower(): real {
            const base = parseUnary();
            if (peek() === "^") {
                pos++;
                return Math.pow(base, parsePower());
            }
            return base;
        }

        function parseUnary(): real {
            if (peek() === "-") {
                pos++;
                return -parseUnary();
            }
            if (peek() === "+") {
                pos++;
                return parseUnary();
            }
            return parsePrimary();
        }

        function parsePrimary(): real {
            if (peek() === "(") {
                pos++;
                const value = parseExpression();
                if (peek() !== ")")
                    throw new Error("missing )");
                pos++;
                return value;
            }

            const ident = /^[a-zA-Z]+/.exec(source.slice(pos));
            if (ident) {
                const name = ident[0].toLowerCase();
                pos += ident[0].length;
                if (name === "pi")
                    return Math.PI;
                if (name === "e")
                    return Math.E;
                if (peek() !== "(")
                    throw new Error("unknown identifier " + name);
                pos++;
                const arg = parseExpression();
                if (peek() !== ")")
                    throw new Error("missing )");
                pos++;
                switch (name) {
                case "sqrt":
                    return Math.sqrt(arg);
                case "abs":
                    return Math.abs(arg);
                case "sin":
                    return Math.sin(arg);
                case "cos":
                    return Math.cos(arg);
                case "tan":
                    return Math.tan(arg);
                case "ln":
                    return Math.log(arg);
                case "log":
                    return Math.log10(arg);
                default:
                    throw new Error("unknown function " + name);
                }
            }

            const number = /^(\d+(\.\d*)?|\.\d+)/.exec(source.slice(pos));
            if (!number)
                throw new Error("expected number");
            pos += number[0].length;
            return parseFloat(number[0]);
        }

        try {
            const result = parseExpression();
            if (pos !== source.length || !Number.isFinite(result))
                return null;
            return result;
        } catch (error) {
            return null;
        }
    }

    function format(value: real): string {
        if (!Number.isFinite(value))
            return "";
        if (Number.isInteger(value))
            return String(value);
        const rounded = Math.round(value * 1e10) / 1e10;
        return String(rounded);
    }
}
