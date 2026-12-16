<!--- SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later --->
<cfsetting showDebugOutput="false">
<cfparam name="url.reporter" default="simple">
<cfparam name="url.directory" default="tests.specs">
<cfparam name="url.recurse" default="true" type="boolean">
<cfinclude template="/testbox/system/runners/HTMLRunner.cfm">
