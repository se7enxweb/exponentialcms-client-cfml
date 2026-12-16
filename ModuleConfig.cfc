// SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
/**
 * The package as a ColdBox (or CommandBox) module: the mapping /exponentialcms and, in WireBox, the client as
 * ExponentialClient@exponentialcms, configured from the module settings:
 *
 *     // config/ColdBox.cfc
 *     moduleSettings = {
 *         exponentialcms: {baseUrl: "https://www.example.com/api/content/v1", token: getSystemSetting("EXPONENTIAL_TOKEN", ""), timeout: 30}
 *     };
 *
 *     property name="exponential" inject="ExponentialClient@exponentialcms";
 */
component {

    this.title = "Exponential CMS client";
    this.author = "7x";
    this.webURL = "https://github.com/se7enxweb/exponentialcms-client-cfml";
    this.description = "Client of the Exponential CMS content REST API";
    this.modelNamespace = "exponentialcms";
    this.cfmapping = "exponentialcms";
    this.autoMapModels = false;
    this.dependencies = [];

    function configure() {
        settings = {
            baseUrl: "",
            token: "",
            timeout: 30,
            userAgent: ""
        };
    }

    function onLoad() {
        binder.map("ExponentialClient@exponentialcms")
            .to("#moduleMapping#.ExponentialClient")
            .initArg(name = "baseUrl", value = settings.baseUrl)
            .initArg(name = "token", value = settings.token)
            .initArg(name = "timeout", value = settings.timeout)
            .initArg(name = "userAgent", value = settings.userAgent)
            .asSingleton();
    }
}
