// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/**
 * The client with its own cfhttp transport against tests/mock_server.py (CI starts it on 127.0.0.1:8765). Skipped
 * when the mock server is not running.
 */
component extends="testbox.system.BaseSpec" {

    variables.mockRoot = "http://127.0.0.1:8765";

    function mockRunning() {
        var answer = new exponentialcms.transports.HttpTransport(timeout = 5).send(method = "GET", url = variables.mockRoot & "/health");
        return answer.status == 200;
    }

    function run() {
        describe("cfhttp transport", function() {

            beforeEach(function() {
                variables.exp = new exponentialcms.ExponentialClient(baseUrl = variables.mockRoot & "/api/content/v1", token = "expk_test", timeout = 10);
            });

            it("reads a content over HTTP", function() {
                var content = exp.content(contentId = 57);
                expect(content.getName()).toBe("About us");
                expect(content.getLocation().getId()).toBe(59);
            }, [], !mockRunning());

            it("reads the answer headers over HTTP", function() {
                var response = exp.getContentApi().getContentWithResponse(contentId = 57);
                expect(response.getEtag()).toBe('"c57"');
                expect(response.getCacheTags()).toBe(["c57", "l59"]);
                expect(exp.contentIfChanged(contentId = 57, etag = '"c57"').isNotModified()).toBeTrue();
            }, [], !mockRunning());

            it("sends the headers and encodes the query", function() {
                var echo = exp.invoke(method = "GET", path = "/echo", query = [["q", "a b/" & chr(252)], ["limit", 10]]);
                var body = echo.getBody();
                expect(body.query).toBe("q=a%20b%2F%C3%BC&limit=10");
                expect(body.headers.authorization).toBe("Bearer expk_test");
                expect(body.headers["user-agent"]).toBe("exponentialcms-client-cfml/" & exp.clientVersion());
                expect(body.headers.accept).toInclude("application/json");
            }, [], !mockRunning());

            it("sends a JSON body over HTTP", function() {
                var echo = exp.invoke(method = "POST", path = "/echo", body = {"text": "Gr" & chr(252) & chr(223) & "e"}).getBody();
                expect(echo.method).toBe("POST");
                expect(echo.headers["content-type"]).toInclude("application/json");
                expect(deserializeJSON(echo.body).text).toBe("Gr" & chr(252) & chr(223) & "e");
                var removed = exp.invoke(method = "DELETE", path = "/echo").getBody();
                expect(removed.method).toBe("DELETE");
                expect(removed.body).toBe("");
            }, [], !mockRunning());

            it("reads UTF-8", function() {
                expect(exp.invoke(method = "GET", path = "/text").getBody().name).toBe("Gr" & chr(252) & chr(223) & "e");
            }, [], !mockRunning());

            it("throws typed problems over HTTP", function() {
                try {
                    exp.content(contentId = 999);
                    fail("no exception");
                } catch (any e) {
                    expect(e.type).toBe("ExponentialCMS.Problem.NotFound", e.message & " " & (e.detail ?: ""));
                    expect(exp.problemOf(e).requestId).toBe("req-4711");
                }
                try {
                    exp.invoke(method = "GET", path = "/rate");
                    fail("no exception");
                } catch (any e) {
                    expect(e.type).toBe("ExponentialCMS.Problem.TooManyRequests", e.message & " " & (e.detail ?: ""));
                    expect(exp.problemOf(e).retryAfter).toBe(30);
                }
                try {
                    exp.invoke(method = "GET", path = "/broken");
                    fail("no exception");
                } catch (any e) {
                    expect(e.type).toBe("ExponentialCMS.Problem", e.message & " " & (e.detail ?: ""));
                    expect(exp.problemOf(e).body).toInclude("Bad gateway");
                }
            }, [], !mockRunning());

            it("throws ExponentialCMS.Transport when the server cannot be reached", function() {
                var offline = new exponentialcms.ExponentialClient(baseUrl = "http://127.0.0.1:9/api/content/v1", timeout = 5);
                try {
                    offline.version();
                    fail("no exception");
                } catch (any e) {
                    expect(e.type).toBe("ExponentialCMS.Transport", e.message & " " & (e.detail ?: ""));
                }
            });
        });
    }
}
