// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/**
 * Sends the requests of ExponentialClient with cfhttp. Another transport (a mock in tests, one with a proxy or
 * client certificate) needs only send() with the same arguments and result.
 */
component {

    /**
     * @timeout The timeout of each request in seconds
     * @proxyServer A proxy host, empty for none
     * @proxyPort The proxy port
     */
    public any function init(numeric timeout = 30, string proxyServer = "", numeric proxyPort = 80) {
        variables.timeout = arguments.timeout;
        variables.proxyServer = arguments.proxyServer;
        variables.proxyPort = arguments.proxyPort;
        return this;
    }

    /**
     * Sends a request. Returns a struct: status (0 when the server could not be reached), headers (a struct,
     * one value per name), body (text) and error (why there is no answer).
     *
     * @method The HTTP method
     * @url The URL
     * @headers The request headers
     * @body The request body (JSON text); none when it is not given
     */
    public struct function send(required string method, required string url, struct headers = {}, string body) {
        var result = {};
        var attributes = {
            method: arguments.method,
            url: arguments.url,
            result: "local.result",
            timeout: variables.timeout,
            charset: "utf-8",
            getAsBinary: "auto",
            redirect: true,
            throwOnError: false
        };
        if (len(variables.proxyServer)) {
            attributes.proxyServer = variables.proxyServer;
            attributes.proxyPort = variables.proxyPort;
        }
        var requestHeaders = arguments.headers;
        var requestBody = isNull(arguments.body) ? "" : arguments.body;
        var hasBody = !isNull(arguments.body);
        try {
            cfhttp(attributeCollection = attributes) {
                for (var name in requestHeaders) {
                    cfhttpparam(type = "header", name = name, value = requestHeaders[name]);
                }
                if (hasBody) {
                    cfhttpparam(type = "body", value = requestBody);
                }
            }
        } catch (any e) {
            return {status: 0, headers: {}, body: "", error: e.message};
        }
        var answerHeaders = headersOf(result);
        var answerBody = textOf(result.fileContent ?: "");
        var errorDetail = trim(result.errorDetail ?: "");
        var answerStatus = statusOf(result);
        // no answer: Lucee and Adobe ColdFusion say "Connection Failure" (status 0 or 408), BoxLang a 502 with an
        // error detail and no headers of a server
        if (trim(answerBody) == "Connection Failure" || (len(errorDetail) && !structCount(answerHeaders))) {
            answerStatus = 0;
        }
        return {
            status: answerStatus,
            headers: answerHeaders,
            body: answerBody,
            error: len(errorDetail) ? errorDetail : (result.statusCode ?: "")
        };
    }

    private numeric function statusOf(required struct result) {
        if (structKeyExists(arguments.result, "status_code") && isNumeric(arguments.result.status_code)) {
            return val(arguments.result.status_code);
        }
        var line = arguments.result.statusCode ?: "";
        return reFind("^[0-9]{3}", line) ? val(left(line, 3)) : 0;
    }

    private struct function headersOf(required struct result) {
        var headers = {};
        var raw = arguments.result.responseHeader ?: {};
        for (var name in raw) {
            var value = raw[name];
            if (isArray(value)) {
                value = arrayLen(value) ? value[1] : "";
            }
            if (isSimpleValue(value)) {
                headers[name] = value;
            }
        }
        return headers;
    }

    private string function textOf(required any content) {
        if (isSimpleValue(arguments.content)) {
            return arguments.content;
        }
        if (isBinary(arguments.content)) {
            return charsetEncode(arguments.content, "utf-8");
        }
        // Adobe ColdFusion: a java.io.ByteArrayOutputStream for a type it does not take for text
        return arguments.content.toString("UTF-8");
    }
}
