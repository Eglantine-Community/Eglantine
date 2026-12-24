# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import re
from dataclasses import dataclass, field
from pathlib import Path

from sexp import plist, read_file


@dataclass
class Interface:
    name: str
    services: list = field(default_factory=list)
    commands: dict = field(default_factory=dict)


def collect(directories):
    interfaces = {}
    aliases = []
    commands = []
    for directory in directories:
        sources = sorted(Path(directory).rglob("*.lisp"))
        if not sources:
            raise ValueError(f"no Lisp sources under {directory}")
        for source in sources:
            for form in read_file(source):
                if not isinstance(form, list) or not form:
                    continue
                if form[0] == "defipc-interface":
                    options, _ = plist(form[2:])
                    interface = interfaces.setdefault(form[1], Interface(form[1]))
                    for service in options.get("services", []):
                        interface.services.append(service if isinstance(service, str) else service[0])
                elif form[0] == "defipc-alias":
                    aliases.append((form[1], form[2], source))
                elif form[0] == "defipc-command":
                    options, _ = plist(form[4:])
                    commands.append((form[1], form[2], form[3], options.get("unserved") == "t", source))
    for service, name, source in aliases:
        if name not in interfaces:
            raise ValueError(f"{source}: alias {service} names unknown interface {name}")
        interfaces[name].services.append(service)
    served = set()
    for name, number, command, unserved, source in commands:
        if name not in interfaces:
            raise ValueError(f"{source}: command {command} names unknown interface {name}")
        if unserved and (name, number) in served:
            continue
        if not unserved:
            served.add((name, number))
        elif number in interfaces[name].commands:
            continue
        interfaces[name].commands[number] = command
    return interfaces


def collect_types(directories):
    types = {}
    for directory in directories:
        for source in sorted(Path(directory).rglob("*.lisp")):
            for form in read_file(source):
                if isinstance(form, list) and form and form[0] == "defipc-type":
                    if types.setdefault(form[1], form[2]) != form[2]:
                        raise ValueError(f"{source}: {form[1]} is declared twice with two layouts")
    return types


PLACEHOLDER = re.compile(r"Cmd\d+\Z")


def merge_overlay(interfaces, overlay):
    upstream = {name: set(interface.commands) for name, interface in interfaces.items()}
    added = set()
    for form in read_file(overlay):
        if form[0] == "defipc-interface":
            if form[1] in interfaces:
                raise ValueError(f"{overlay}: xspe already declares {form[1]}")
            interfaces[form[1]] = Interface(form[1])
        elif form[0] == "defipc-command":
            name, number, command = form[1], form[2], form[3]
            if name not in interfaces:
                raise ValueError(f"{overlay}: {command} names unknown interface {name}")
            if (name, number) in added:
                raise ValueError(f"{overlay}: {name} command {number} is declared twice")
            if number in upstream.get(name, ()) and not PLACEHOLDER.match(interfaces[name].commands[number]):
                raise ValueError(
                    f"{overlay}: xspe already names {name} command {number} "
                    f"{interfaces[name].commands[number]}, remove the local declaration"
                )
            added.add((name, number))
            interfaces[name].commands[number] = command
        else:
            raise ValueError(f"{overlay}: unknown form {form[0]}")
