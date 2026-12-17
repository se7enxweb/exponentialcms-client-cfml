// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/** The client against a mock transport: parsing, parameters, problems, conditional requests. */
component extends="testbox.system.BaseSpec" {

    function newClient(any transport, string token = "") {
        return new exponentialcms.ExponentialClient(
            baseUrl = "https://www.example.com/api/content/v1/",
            token = arguments.token,
            transport = arguments.transport
        );
    }

    function caught(required any fn) {
        try {
            arguments.fn();
        } catch (any e) {
            return e;
        }
        fail("no exception");
    }

    function run() {
        describe("ExponentialClient", function() {

            beforeEach(function() {
                variables.mock = new tests.resources.MockTransport();
                variables.exp = newClient(variables.mock);
            });

            it("reads the version", function() {
                mock.json("/version", "version.json");
                var version = exp.version();
                expect(version.getKernel()).toBe("6.0.15stable");
                expect(version.getApi()).toBe(1);
                expect(version.getGraphql().getEnabled()).toBeTrue();
                expect(version.getOpenapi().getHash()).toBe("89e87004e090");
                var sent = mock.getRequests()[1];
                expect(sent.method).toBe("GET");
                expect(sent.url).toBe("https://www.example.com/api/content/v1/version");
                expect(sent.headers["User-Agent"]).toBe("exponentialcms-client-cfml/" & exp.clientVersion());
                expect(structKeyExists(sent.headers, "Authorization")).toBeFalse();
            });

            it("reads a content with its location and fields", function() {
                mock.json("/content/57", "content.json");
                var content = exp.content(contentId = 57);
                expect(content.getModelName()).toBe("Content");
                expect(content.getId()).toBe(57);
                expect(content.getName()).toBe("About us");
                expect(content.getLanguages()).toBe(["eng-GB", "ger-DE"]);
                expect(content.getPublished()).toBe("2026-11-02T10:15:00+00:00");
                expect(content.getLocation().getPathString()).toBe("/1/2/59/");
                expect(content.getLocation().getHidden()).toBeFalse();
                expect(content.getFields().title).toBe("About us");
                expect(content.getRaw().extra).toBe("a property newer than this client");
                var intro = exp.field(content, "intro", "RichText");
                expect(intro.getText()).toBe("Who we are.");
                expect(intro.hasXml()).toBeFalse();
                expect(intro.getLinks()).toBe([]);
                expect(isNull(exp.field(content, "image", "RichText"))).toBeTrue();
                expect(isNull(exp.field(content, "missing", "RichText"))).toBeTrue();
            });

            it("reads null values as missing", function() {
                mock.json("/locations/2/children", "children.json");
                var item = exp.children(locationId = 2).getItems()[1];
                expect(item.hasLocation()).toBeFalse();
                expect(isNull(item.getLocation())).toBeTrue();
                expect(item.hasPublished()).toBeFalse();
                expect(item.hasOwnerId()).toBeFalse();
                expect(item.getFields()).toBe({});
            });

            it("sends the parameters of a page", function() {
                mock.json("/locations/2/children?lang=eng-GB&limit=10&sort=PUBLISHED&order=DESC&class=article%2Cfolder&depth=2", "children.json");
                var page = exp.children(locationId = 2, lang = "eng-GB", limit = 10, sort = "PUBLISHED", order = "DESC", classes = "article,folder", depth = 2);
                expect(page.getTotal()).toBe(3);
                expect(page.getNextCursor()).toBe("bG9jOjU5");
                expect(page.getLinks().hasPrev()).toBeFalse();
            });

            it("refuses a value that is not one of an enumeration", function() {
                var e = caught(function() {
                    exp.children(locationId = 2, sort = "RANDOM");
                });
                expect(e.type).toBe("ExponentialCMS.InvalidArgument");
                expect(arrayLen(mock.getRequests())).toBe(0);
            });

            it("follows the cursors", function() {
                mock.json("/locations/2/children?limit=1&offset=0", "children.json");
                mock.json("/locations/2/children?limit=1&cursor=bG9jOjU5", "children-last.json");
                var names = [];
                for (var item in exp.allChildren(locationId = 2, limit = 1, offset = 0)) {
                    arrayAppend(names, item.getName());
                }
                expect(names).toBe(["About us", "Team", "Jobs"]);
                expect(arrayLen(mock.getRequests())).toBe(2);
            });

            it("encodes the path and the query", function() {
                mock.json("/resolve?urlAlias=%2FAbout%20us&path=%2FAbout%20us", "content.json");
                mock.json("/content/remote/a%2Fb%20c", "content.json");
                mock.json("/search?q=team%20work&class=article&parentLocationId=2", "children.json");
                expect(exp.resolve(path = "/About us").getId()).toBe(57);
                expect(exp.contentByRemoteId(remoteId = "a/b c").getId()).toBe(57);
                expect(exp.search(q = "team work", classes = "article", parentLocationId = 2).getTotal()).toBe(3);
            });

            it("posts a JSON body", function() {
                mock.answer(pathAndQuery = "/editorial/approvals/12/comments", body = '{"id":12}');
                var item = exp.getApi("editorial").editorialApprovalComment(itemId = 12, body = {"text": "Looks good"});
                expect(item.getModelName()).toBe("EditorialInboxItem");
                var sent = mock.getRequests()[1];
                expect(sent.method).toBe("POST");
                expect(sent.headers["Content-Type"]).toBe("application/json");
                expect(deserializeJSON(sent.body)).toBe({"text": "Looks good"});
            });

            it("sends no body when an optional one is left out", function() {
                mock.answer(pathAndQuery = "/editorial/approvals/12/approve", body = '{"id":12}');
                exp.getApi("editorial").editorialApprovalApprove(itemId = 12);
                var sent = mock.getRequests()[1];
                expect(sent.method).toBe("POST");
                expect(sent.hasBody).toBeFalse();
                expect(structKeyExists(sent.headers, "Content-Type")).toBeFalse();
            });

            it("throws a typed problem for a refused write", function() {
                mock.answer(pathAndQuery = "/editorial/approvals/12/comments", status = 403,
                    body = '{"type":"about:blank","title":"Forbidden","status":403,"code":"forbidden","detail":"Not a participant.","requestId":"req-1"}');
                var e = caught(function() {
                    exp.getApi("editorial").editorialApprovalComment(itemId = 12, body = {"text": "x"});
                });
                expect(e.type).toBe("ExponentialCMS.Problem.Forbidden");
                var problem = exp.problemOf(e);
                expect(problem.status).toBe(403);
                expect(problem.code).toBe("forbidden");
                expect(problem.requestId).toBe("req-1");
            });

            it("sends a list comma separated", function() {
                mock.answer(pathAndQuery = "/access/check?functions=content%2Fread%2Ccontent%2Fedit", body = "{}");
                exp.getApi("access").accessCheck(functions = ["content/read", "content/edit"]);
                expect(mock.getRequests()[1].method).toBe("GET");
                expect(caught(function() {
                    exp.getApi("nothing");
                }).type).toBe("ExponentialCMS.InvalidArgument");
            });

            it("throws a typed problem for 404", function() {
                mock.answer(pathAndQuery = "/content/999", status = 404, body = mock.fixture("not-found.json"));
                var e = caught(function() {
                    exp.content(contentId = 999);
                });
                expect(e.type).toBe("ExponentialCMS.Problem.NotFound");
                expect(e.errorCode).toBe("not_found");
                expect(e.message).toBe("404 Not found (not_found): No content with the id 999.");
                var problem = exp.problemOf(e);
                expect(problem.status).toBe(404);
                expect(problem.requestId).toBe("req-4711");
                expect(problem.problem.getCode()).toBe("not_found");
            });

            it("can be caught by its type", function() {
                mock.answer(pathAndQuery = "/content/999", status = 404, body = mock.fixture("not-found.json"));
                var found = false;
                try {
                    exp.content(contentId = 999);
                } catch (ExponentialCMS.Problem.NotFound e) {
                    found = true;
                }
                expect(found).toBeTrue();
            });

            it("carries Retry-After of 429", function() {
                mock.answer(pathAndQuery = "/version", status = 429,
                    body = '{"type":"about:blank","title":"Too many requests","status":429,"code":"rate_limited"}',
                    headers = {"Retry-After": "30"});
                var e = caught(function() {
                    exp.version();
                });
                expect(e.type).toBe("ExponentialCMS.Problem.TooManyRequests");
                expect(exp.problemOf(e).retryAfter).toBe(30);
            });

            it("throws ExponentialCMS.Problem for an answer that is not a problem", function() {
                mock.answer(pathAndQuery = "/version", status = 502, body = "<html>Bad gateway</html>", headers = {"Content-Type": "text/html"});
                var e = caught(function() {
                    exp.version();
                });
                expect(e.type).toBe("ExponentialCMS.Problem");
                expect(e.message).toBe("HTTP 502");
                expect(exp.problemOf(e).body).toBe("<html>Bad gateway</html>");
            });

            it("throws ExponentialCMS.Transport when there is no answer", function() {
                var offline = {
                    send: function() {
                        return {status: 0, headers: {}, body: "", error: "Connection Failure"};
                    }
                };
                var e = caught(function() {
                    newClient(offline).version();
                });
                expect(e.type).toBe("ExponentialCMS.Transport");
            });

            it("makes conditional requests", function() {
                mock.answer(pathAndQuery = "/content/57", status = 304, headers = {"ETag": '"v1"'});
                var response = exp.contentIfChanged(contentId = 57, etag = '"v1"');
                expect(response.isNotModified()).toBeTrue();
                expect(isNull(response.getBody())).toBeTrue();
                expect(mock.getRequests()[1].headers["If-None-Match"]).toBe('"v1"');
                var e = caught(function() {
                    response.require();
                });
                expect(e.type).toBe("ExponentialCMS.NoValue");
            });

            it("reads the answer headers", function() {
                mock.json("/content/57", "content.json", {"ETag": '"v2"', "X-Exponential-Schema": "000000000000", "X-Exponential-Cache-Tags": "c57 l59 s1"});
                var response = exp.getContentApi().getContentWithResponse(contentId = 57);
                expect(response.getStatus()).toBe(200);
                expect(response.getEtag()).toBe('"v2"');
                expect(response.getSchemaHash()).toBe("000000000000");
                expect(response.hasSchemaDrift()).toBeTrue();
                expect(response.getCacheTags()).toBe(["c57", "l59", "s1"]);
                expect(response.require().getId()).toBe(57);
            });

            it("sends the token", function() {
                mock.json("/version", "version.json");
                newClient(mock, "expk_test").version();
                expect(mock.getRequests()[1].headers["Authorization"]).toBe("Bearer expk_test");
            });

            it("knows its contract", function() {
                expect(len(exp.schemaHash())).toBe(12);
                var e = caught(function() {
                    new exponentialcms.ExponentialClient(baseUrl = "ftp://example.com");
                });
                expect(e.type).toBe("ExponentialCMS.InvalidArgument");
            });
        });
    }
}
