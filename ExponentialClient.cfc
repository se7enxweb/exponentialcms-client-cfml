// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/**
 * The Exponential content REST API (/api/content/v1) for CFML: Lucee 5.4 and 6, Adobe ColdFusion 2021, 2023 and
 * 2025, and BoxLang.
 *
 *     client = new exponentialcms.ExponentialClient(baseUrl = "https://www.example.com/api/content/v1");
 *     writeOutput(client.version().getKernel());
 *     page = client.children(locationId = 2, limit = 10, sort = "PUBLISHED", order = "DESC");
 *     for (item in page.getItems()) writeOutput(item.getName());
 *
 * Every value is a component of models/ (Content, ContentPage, Location, Version ...). The generated operations,
 * with every parameter of the contract and the whole answer (<operation>WithResponse: status, ETag, schema hash,
 * cache tags), are getApi(tag) (getApi("editorial"), getApi("media") ...) and, for short, getContentApi(),
 * getContractApi() and getClassesApi(). A JSON request body is the argument body, a struct.
 *
 * An answer that is not a success throws ExponentialCMS.Problem.<Name> (NotFound, TooManyRequests ...; another
 * status ExponentialCMS.Problem); problemOf(e) reads the problem back. A server that cannot be reached throws
 * ExponentialCMS.Transport.
 */
component {

    /**
     * A client for one API root.
     *
     * @baseUrl The API root of the installation, e.g. https://www.example.com/api/content/v1
     * @token A personal API key (expk_...) or an OAuth2 access token; empty for anonymous requests
     * @timeout The timeout of each request in seconds
     * @userAgent The User-Agent; default exponentialcms-client-cfml/<version>
     * @transport Sends the requests; default transports/HttpTransport.cfc (cfhttp). Anything with the same send() works
     */
    public any function init(
        required string baseUrl,
        string token = "",
        numeric timeout = 30,
        string userAgent = "",
        any transport
    ) {
        var root = trim(arguments.baseUrl);
        while (len(root) && right(root, 1) == "/") {
            root = left(root, len(root) - 1);
        }
        if (!reFindNoCase("^https?://", root)) {
            throw(type = "ExponentialCMS.InvalidArgument", message = "the API root is an http or https URL: " & arguments.baseUrl);
        }
        variables.baseUrl = root;
        variables.token = arguments.token;
        variables.contract = new operations.Contract();
        variables.userAgent = len(arguments.userAgent) ? arguments.userAgent : "exponentialcms-client-cfml/" & variables.contract.clientVersion();
        variables.transport = isNull(arguments.transport) ? new transports.HttpTransport(timeout = arguments.timeout) : arguments.transport;
        variables.models = new models.Models();
        variables.apis = {};
        variables.contentApi = getApi("content");
        variables.contractApi = getApi("contract");
        variables.classesApi = getApi("classes");
        return this;
    }

    /**
     * The generated operations of a tag of the contract: content, contract, classes, editorial, media, access ...
     * (the components of operations/).
     *
     * @tag The tag
     */
    public any function getApi(required string tag) {
        var key = lCase(arguments.tag);
        if (!structKeyExists(variables.apis, key)) {
            var names = variables.contract.tags();
            if (!arrayFind(names, key)) {
                throw(type = "ExponentialCMS.InvalidArgument", message = "no operations " & arguments.tag & "; the tags are " & arrayToList(names, ", "));
            }
            variables.apis[key] = variables.contract.api(key, this);
        }
        return variables.apis[key];
    }

    /** The API root, without a trailing slash. */
    public string function getBaseUrl() {
        return variables.baseUrl;
    }

    /** The generated content operations (content, locations, children, resolve, search). */
    public any function getContentApi() {
        return variables.contentApi;
    }

    /** The generated contract operations (version, OpenAPI document). */
    public any function getContractApi() {
        return variables.contractApi;
    }

    /** The generated class operations. */
    public any function getClassesApi() {
        return variables.classesApi;
    }

    /** The factory of the value types (models/Models.cfc). */
    public any function getModels() {
        return variables.models;
    }

    /** The schema hash of the contract this client was generated from. */
    public string function schemaHash() {
        return variables.contract.schemaHash();
    }

    /** The version of this client. */
    public string function clientVersion() {
        return variables.contract.clientVersion();
    }

    // --- the operations, short -------------------------------------------------------------------------------

    /** The API version, the kernel version and the schema hashes (GET /version). Returns a Version. */
    public any function version() {
        return variables.contractApi.getVersion();
    }

    /**
     * A content by its id (GET /content/{contentId}). Returns a Content.
     *
     * @contentId The content object id
     * @lang The translation to read (eng-GB)
     * @imageAliases Comma separated image aliases each image field lists
     */
    public any function content(required numeric contentId, string lang, string imageAliases) {
        return variables.contentApi.getContent(argumentCollection = arguments);
    }

    /**
     * A content, conditional: with the ETag of an earlier answer the ExponentialResponse is isNotModified() when
     * nothing changed.
     *
     * @contentId The content object id
     * @etag The ETag of an earlier answer (getEtag()); empty for an unconditional request
     */
    public any function contentIfChanged(required numeric contentId, string etag = "") {
        return variables.contentApi.getContentWithResponse(contentId = arguments.contentId, ifNoneMatch = arguments.etag);
    }

    /**
     * A content by its remote id (GET /content/remote/{remoteId}). Returns a Content.
     *
     * @remoteId The remote id
     * @lang The translation to read
     * @imageAliases Comma separated image aliases
     */
    public any function contentByRemoteId(required string remoteId, string lang, string imageAliases) {
        return variables.contentApi.getContentByRemoteId(argumentCollection = arguments);
    }

    /**
     * The content of a location (GET /locations/{locationId}). Returns a Content.
     *
     * @locationId The location (node) id
     * @lang The translation to read
     * @imageAliases Comma separated image aliases
     */
    public any function location(required numeric locationId, string lang, string imageAliases) {
        return variables.contentApi.getLocation(argumentCollection = arguments);
    }

    /**
     * A page of the children of a location (GET /locations/{locationId}/children). Returns a ContentPage.
     * Takes the named arguments of ContentApi.listChildren: lang, imageAliases, limit, offset, cursor, sort
     * (PATH, PUBLISHED, MODIFIED, SECTION, DEPTH, CLASS_IDENTIFIER, CLASS_NAME, PRIORITY, NAME, NODE_ID), order
     * (ASC, DESC), classes, depth.
     *
     * @locationId The location (node) id
     */
    public any function children(required numeric locationId) {
        return variables.contentApi.listChildren(argumentCollection = arguments);
    }

    /**
     * Every child of a location, page after page, following getNextCursor(): calls callback(content) for each.
     * Takes the named arguments of children(); limit is the page size. Returns the number of children.
     *
     * @locationId The location (node) id
     * @callback A function that takes a Content
     */
    public numeric function eachChild(required numeric locationId, required any callback) {
        var args = {};
        for (var key in arguments) {
            if (key != "callback" && !isNull(arguments[key])) {
                args[key] = arguments[key];
            }
        }
        var count = 0;
        while (true) {
            var page = variables.contentApi.listChildren(argumentCollection = args);
            for (var item in page.getItems()) {
                arguments.callback(item);
                count++;
            }
            var cursor = page.getNextCursor();
            if (isNull(cursor) || !len(cursor) || !arrayLen(page.getItems())) {
                return count;
            }
            structDelete(args, "offset");
            args.cursor = cursor;
        }
    }

    /**
     * Every child of a location as one array, following the cursors. Takes the named arguments of children().
     *
     * @locationId The location (node) id
     */
    public array function allChildren(required numeric locationId) {
        var items = [];
        var collect = function(item) {
            arrayAppend(items, arguments.item);
        };
        var args = {callback: collect};
        for (var key in arguments) {
            if (!isNull(arguments[key])) {
                args[key] = arguments[key];
            }
        }
        eachChild(argumentCollection = args);
        return items;
    }

    /**
     * The content at a URL path of the site, e.g. /About-us (GET /resolve). Returns a Content. The address is sent
     * as urlAlias and as the deprecated path, so that older kernels, which require path, answer too.
     *
     * @path The URL alias; / is the root of the siteaccess
     * @lang The translation to read
     * @imageAliases Comma separated image aliases
     */
    public any function resolve(required string path, string lang, string imageAliases) {
        // the address goes as urlAlias and as the deprecated path: current kernels take urlAlias, older ones
        // require path
        var args = {urlAlias: arguments.path, path: arguments.path};
        if (!isNull(arguments.lang)) {
            args.lang = arguments.lang;
        }
        if (!isNull(arguments.imageAliases)) {
            args.imageAliases = arguments.imageAliases;
        }
        return variables.contentApi.resolvePath(argumentCollection = args);
    }

    /**
     * A page of a search (GET /search). Returns a ContentPage. Takes the named arguments of ContentApi.search:
     * classes, parentLocationId, lang, imageAliases, limit, offset, cursor.
     *
     * @q The words to search for
     */
    public any function search(required string q) {
        return variables.contentApi.search(argumentCollection = arguments);
    }

    /** The content classes (GET /classes). Returns a ContentClassList. */
    public any function classes() {
        return variables.classesApi.listClasses();
    }

    /**
     * One content class (GET /classes/{identifier}). Returns a ContentClass.
     *
     * @identifier The class identifier
     */
    public any function contentClass(required string identifier) {
        return variables.classesApi.getClass(identifier = arguments.identifier);
    }

    /** The OpenAPI document of the installation (GET /openapi.json) as a struct. */
    public struct function openApiDocument() {
        return variables.contractApi.getOpenApiDocument();
    }

    /**
     * A field of a content as one of the value types, e.g. field(content, "intro", "RichText"). The fields of a
     * content depend on its class; the answer has them as structs, arrays, strings and numbers.
     *
     * @content A Content
     * @identifier The field identifier
     * @type The value type: RichText, Image, Link, Price ... (an array field gives an array of them)
     */
    public any function field(required any content, required string identifier, required string type) {
        var fields = arguments.content.getFields();
        if (!structKeyExists(fields, arguments.identifier) || isNull(fields[arguments.identifier])) {
            return javaCast("null", "");
        }
        var value = fields[arguments.identifier];
        if (isArray(value)) {
            return variables.models.buildArray(arguments.type, value);
        }
        if (isStruct(value)) {
            return variables.models.build(arguments.type, value);
        }
        return javaCast("null", "");
    }

    /**
     * The problem of an exception this client threw (ExponentialCMS.Problem.*): a struct with status, type
     * (the exception type), code, title, detail, requestId, retryAfter (seconds, 0 when the answer names none),
     * problem (a Problem, or missing when the body was not one) and body.
     *
     * @exception The caught exception
     */
    public struct function problemOf(required any exception) {
        var result = {status: 0, type: arguments.exception.type ?: "", code: "", title: "", detail: "", requestId: "", retryAfter: 0, body: ""};
        var info = arguments.exception.extendedInfo ?: "";
        if (len(info) && isJSON(info)) {
            var data = deserializeJSON(info);
            for (var key in ["status", "code", "title", "detail", "requestId", "retryAfter", "body"]) {
                if (structKeyExists(data, key) && !isNull(data[key])) {
                    result[key] = data[key];
                }
            }
            if (structKeyExists(data, "problem") && !isNull(data.problem) && isStruct(data.problem)) {
                result.problem = variables.models.build("Problem", data.problem);
            }
        }
        return result;
    }

    // --- used by the generated operations ----------------------------------------------------------------------

    /**
     * Percent-encodes a path segment or a query component (UTF-8, a space is %20). A whole number is written
     * without decimals.
     *
     * @value The value
     */
    public string function encode(required any value) {
        var text = toString(arguments.value);
        if (reFind("^-?[0-9]+\.0+$", text)) {
            text = listFirst(text, ".");
        }
        var encoded = createObject("java", "java.net.URLEncoder").encode(javaCast("string", text), "UTF-8");
        return replace(replace(encoded, "+", "%20", "all"), "%7E", "~", "all");
    }

    /**
     * Sends a request of an operation and reads the answer: an ExponentialResponse, or an exception.
     *
     * @method The HTTP method
     * @path The path below the API root, with its parameters
     * @query An array of [name, value] pairs
     * @headers The headers of the operation (If-None-Match)
     * @model The value type of a success; empty for a struct
     * @body The JSON request body (a struct or an array), sent with serializeJSON() as application/json; none when
     * it is not given
     */
    public any function invoke(
        required string method,
        required string path,
        array query = [],
        struct headers = {},
        string model = "",
        any body
    ) {
        var endpoint = variables.baseUrl & arguments.path;
        var separator = "?";
        for (var pair in arguments.query) {
            endpoint &= separator & encode(pair[1]) & "=" & encode(pair[2]);
            separator = "&";
        }
        var sent = {
            "Accept": "application/json, application/problem+json;q=0.9",
            "User-Agent": variables.userAgent
        };
        if (len(variables.token)) {
            sent["Authorization"] = "Bearer " & variables.token;
        }
        structAppend(sent, arguments.headers, true);
        var answer = {};
        if (isNull(arguments.body)) {
            answer = variables.transport.send(method = arguments.method, url = endpoint, headers = sent);
        } else {
            sent["Content-Type"] = "application/json";
            answer = variables.transport.send(method = arguments.method, url = endpoint, headers = sent, body = serializeJSON(arguments.body));
        }
        var status = answer.status;
        var responseHeaders = answer.headers;
        var answerBody = answer.body;
        if (status == 0) {
            throw(type = "ExponentialCMS.Transport", message = arguments.method & " " & endpoint & ": " & (answer.error ?: "no answer"));
        }
        if (status == 304) {
            return new ExponentialResponse(status = status, headers = responseHeaders, schemaHash = schemaHash());
        }
        if (status >= 200 && status < 300) {
            if (!len(trim(answerBody))) {
                return new ExponentialResponse(status = status, headers = responseHeaders, schemaHash = schemaHash());
            }
            if (!isJSON(answerBody)) {
                throw(type = "ExponentialCMS.Transport", message = "the answer of " & endpoint & " is not JSON");
            }
            var data = deserializeJSON(answerBody);
            var value = len(arguments.model) && isStruct(data) ? variables.models.build(arguments.model, data) : data;
            return new ExponentialResponse(status = status, headers = responseHeaders, body = value, schemaHash = schemaHash());
        }
        throwProblem(status, responseHeaders, answerBody);
    }

    private void function throwProblem(required numeric status, required struct headers, required string body) {
        var info = {status: arguments.status, code: "", title: "", detail: "", requestId: "", retryAfter: retryAfterOf(arguments.headers), body: arguments.body};
        var message = "HTTP " & arguments.status;
        if (len(arguments.body) && isJSON(arguments.body)) {
            var data = deserializeJSON(arguments.body);
            if (isStruct(data) && structKeyExists(data, "title")) {
                info.problem = data;
                for (var key in ["code", "title", "detail", "requestId"]) {
                    if (structKeyExists(data, key) && !isNull(data[key]) && isSimpleValue(data[key])) {
                        info[key] = data[key];
                    }
                }
                message = arguments.status & " " & info.title & " (" & info.code & ")" & (len(info.detail) ? ": " & info.detail : "");
            }
        }
        var types = variables.contract.problemTypes();
        var type = structKeyExists(types, arguments.status) ? "ExponentialCMS.Problem." & types[arguments.status] : "ExponentialCMS.Problem";
        throw(type = type, message = message, detail = info.detail, errorCode = info.code, extendedInfo = serializeJSON(info));
    }

    private numeric function retryAfterOf(required struct headers) {
        if (!structKeyExists(arguments.headers, "Retry-After")) {
            return 0;
        }
        var value = trim(arguments.headers["Retry-After"]);
        if (reFind("^[0-9]+$", value)) {
            return val(value);
        }
        try {
            var when = parseDateTime(value);
            return max(0, dateDiff("s", dateConvert("local2utc", now()), when));
        } catch (any e) {
            return 0;
        }
    }
}
