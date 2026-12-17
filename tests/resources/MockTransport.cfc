// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/** A transport that answers from fixtures and records every request: the client without a network. */
component {

    public any function init() {
        variables.answers = {};
        variables.requests = [];
        return this;
    }

    /** Registers an answer for a path and query below the API root. */
    public any function answer(required string pathAndQuery, numeric status = 200, string body = "", struct headers = {}) {
        var h = {"Content-Type": arguments.status >= 400 ? "application/problem+json" : "application/json"};
        structAppend(h, arguments.headers, true);
        variables.answers[arguments.pathAndQuery] = {status: arguments.status, body: arguments.body, headers: h};
        return this;
    }

    /** Registers a fixture of tests/fixtures as a 200 answer. */
    public any function json(required string pathAndQuery, required string fixtureName, struct headers = {}) {
        return answer(pathAndQuery = arguments.pathAndQuery, body = this.fixture(arguments.fixtureName), headers = arguments.headers);
    }

    public string function fixture(required string name) {
        return fileRead(expandPath("/tests/fixtures/" & arguments.name), "utf-8");
    }

    public array function getRequests() {
        return variables.requests;
    }

    public struct function send(required string method, required string url, struct headers = {}, string body) {
        var key = reReplace(arguments.url, "^https?://[^/]+/api/content/v1", "");
        arrayAppend(variables.requests, {method: arguments.method, url: arguments.url, key: key, headers: arguments.headers,
            body: isNull(arguments.body) ? "" : arguments.body, hasBody: !isNull(arguments.body)});
        if (structKeyExists(variables.answers, key)) {
            var a = variables.answers[key];
            return {status: a.status, headers: a.headers, body: a.body, error: ""};
        }
        return {
            status: 404,
            headers: {"Content-Type": "application/problem+json"},
            body: '{"type":"about:blank","title":"Not found","status":404,"code":"not_found","detail":"no mock for ' & key & '"}',
            error: ""
        };
    }
}
