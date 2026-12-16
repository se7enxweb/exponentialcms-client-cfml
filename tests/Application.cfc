// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
component {
    this.name = "exponentialcms-client-tests";
    this.sessionManagement = false;
    this.setClientCookies = false;

    variables.testsPath = getDirectoryFromPath(getCurrentTemplatePath());
    variables.rootPath = createObject("java", "java.io.File").init(variables.testsPath & "..").getCanonicalPath() & "/";

    this.mappings["/tests"] = variables.testsPath;
    this.mappings["/exponentialcms"] = variables.rootPath;
    this.mappings["/testbox"] = variables.rootPath & "testbox/";
}
