// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/**
 * A successful answer of the content API: status, headers and value. isNotModified() is true for 304 Not Modified
 * (a conditional request whose ETag is still current); then the body is null.
 */
component {

    /**
     * @status The HTTP status
     * @headers The headers, a struct
     * @body The value; missing for 304
     * @schemaHash The schema hash of the client's contract, for hasSchemaDrift()
     */
    public any function init(required numeric status, struct headers = {}, any body, string schemaHash = "") {
        variables.status = arguments.status;
        variables.headers = arguments.headers;
        variables.clientSchemaHash = arguments.schemaHash;
        if (!isNull(arguments.body)) {
            variables.body = arguments.body;
        }
        return this;
    }

    /** The HTTP status: 200, 304 ... */
    public numeric function getStatus() {
        return variables.status;
    }

    /** The value (a component of models/ or a struct), or null for 304. */
    public any function getBody() {
        if (structKeyExists(variables, "body")) {
            return variables.body;
        }
        return javaCast("null", "");
    }

    /** The value; throws ExponentialCMS.NoValue when the answer has none (304). */
    public any function require() {
        if (!structKeyExists(variables, "body")) {
            throw(type = "ExponentialCMS.NoValue", message = "the answer (" & variables.status & ") has no value");
        }
        return variables.body;
    }

    /** Whether the answer is 304 Not Modified. */
    public boolean function isNotModified() {
        return variables.status == 304;
    }

    /** The headers of the answer, a struct (one value per name). */
    public struct function getHeaders() {
        return variables.headers;
    }

    /**
     * A header, in any case of its name; empty when the answer has none.
     *
     * @name The header name
     */
    public string function getHeader(required string name) {
        for (var key in variables.headers) {
            if (key == arguments.name) {
                return variables.headers[key];
            }
        }
        return "";
    }

    /** The version of this answer, for ifNoneMatch; empty when the answer has none. */
    public string function getEtag() {
        return getHeader("ETag");
    }

    /** The schema hash of the contract the answer follows (X-Exponential-Schema); empty when the answer has none. */
    public string function getSchemaHash() {
        return getHeader("X-Exponential-Schema");
    }

    /**
     * Whether the server answered with another contract than the client's: the answer names a schema hash and it
     * differs. The client keeps working; a newer one knows the newer fields.
     */
    public boolean function hasSchemaDrift() {
        var serverHash = getSchemaHash();
        return len(serverHash) && len(variables.clientSchemaHash) && compare(serverHash, variables.clientSchemaHash) != 0;
    }

    /** The cache tags of the answer (X-Exponential-Cache-Tags), an array, for purging a cache in front of the client. */
    public array function getCacheTags() {
        return listToArray(getHeader("X-Exponential-Cache-Tags"), ", " & chr(9));
    }
}
