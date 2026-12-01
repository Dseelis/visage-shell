"""Build the Ryoku picker with the Qt SDK already on CachyOS."""

import argparse
import json
import re
import os
from pathlib import Path
import shutil
import subprocess
import xml.etree.ElementTree as ET

MODULE = "Ryoku.Ryogami"
SINGLETONS = ("Daemon", "GpuDevices", "Library", "Settings", "Tasks")
TYPES = ("CardField", "LibraryView", "RemoteResults", "SettingValue")


def run(*args, cwd=None):
    subprocess.run(args, cwd=cwd, check=True)


def settings_schema(table):
    entries = []
    fields = {"Key": "key", "Type": "type", "Default": "default",
              "DefaultSmall": "defaultSmall", "Min": "min", "Max": "max",
              "Step": "step", "Options": "options"}
    quoted = r'"(?:[^"\\]|\\.)*"'
    atom = rf'(?:{quoted}|float64\([^)]+\)|fp\([^)]+\)|-?\d+(?:\.\d+)?|true|false|\[\]string\{{[^}}]*\}})'
    for line in table.splitlines():
        if not line.lstrip().startswith("{Key:"):
            continue
        entry = {}
        for name, key in fields.items():
            match = re.search(rf"(?:\{{|, ){name}: ({atom})", line)
            if not match:
                continue
            value = match[1]
            if value.startswith(("fp(", "float64(")):
                value = value.split("(", 1)[1][:-1]
            elif value.startswith("[]string"):
                value = "[" + ",".join(re.findall(quoted, value)) + "]"
            entry[key] = json.loads(value)
        if "key" in entry and "type" in entry:
            entries.append(entry)
    return entries


def port_transport(source):
    """Keep Ryoku's request/event client and use a private child pipe."""
    core = source / "core"
    header = core / "daemon.h"
    header.write_text(header.read_text().replace("QLocalSocket", "QProcess"))
    transport = core / "daemon.cpp"
    body = transport.read_text().replace("#include <QLocalSocket>", "#include <QProcess>")
    body = body.replace("new QLocalSocket", "new QProcess")
    body = body.replace("QLocalSocket::connected", "QProcess::started")
    body = body.replace("QLocalSocket::disconnected", "QProcess::finished")
    body = body.replace("QLocalSocket::errorOccurred", "QProcess::errorOccurred")
    body = body.replace("QLocalSocket::readyRead", "QProcess::readyReadStandardOutput")
    body = body.replace("QLocalSocket::ConnectedState", "QProcess::Running")
    body = body.replace("QLocalSocket::UnconnectedState", "QProcess::NotRunning")
    body = body.replace("    m_socket->connectToServer(socketPath());",
                        '    const auto backend = qEnvironmentVariable("VISAGE_RYOGAMI_BACKEND");\n'
                        '    if (!backend.isEmpty()) {\n'
                        '        m_socket->setProcessChannelMode(QProcess::ForwardedErrorChannel);\n'
                        '        m_socket->start(QStringLiteral("/usr/bin/python3"), {backend});\n'
                        '    }')
    body = body.replace("    if (m_socket->state() != QProcess::NotRunning)\n        m_socket->abort();\n", "")
    body = body.replace("m_socket->readAll()", "m_socket->readAllStandardOutput()")
    body = body.replace("        m_socket->flush();\n", "")
    transport.write_text(body)


def configure_picker_tabs(module):
    tabs = module / "CollectionTabs.qml"
    source = tabs.read_text()
    hidden_tabs = ('{ value: "rices",', '{ value: "themes",')
    filtered = "".join(line for line in source.splitlines(keepends=True)
                       if not line.lstrip().startswith(hidden_tabs))
    filtered = filtered.replace("The four libraries as masthead tabs", "The libraries as masthead tabs")
    if filtered != source:
        tabs.write_text(filtered)


def configure_picker_filters(module):
    # Each collection keeps its own facets. Only the wallpaper view uses the
    # existing sticky settings, which older installs already have saved.
    picker = module / "Picker.qml"
    text = picker.read_text()
    text = text.replace("        view: libraryView\n", """        wallpaperView: libraryView
        view: collection === "workshop" ? workshopView : wallpaperView
""")
    text = text.replace("""        id: libraryView
        collection: pickerState.collection
    }
""", """        id: libraryView
        collection: pickerState.collection === "workshop" ? "wallpapers" : pickerState.collection
    }

    LibraryView {
        id: workshopView
        collection: "workshop"
    }
""")
    picker.write_text(text)

    state = module / "PickerState.qml"
    text = state.read_text()
    text = text.replace("    property LibraryView view\n    property CardField field\n",
                        "    property LibraryView view\n    property LibraryView wallpaperView\n    property CardField field\n")
    text = text.replace("        if (state.view)\n            state.view.collection = name\n", "")
    state.write_text(text)

    bar = module / "FilterBar.qml"
    text = bar.read_text()
    text = text.replace("        if (root._restoring || !root.sticky) return\n",
                        '        if (root._restoring || !root.sticky || root.collection !== "wallpapers") return\n')
    text = text.replace("        if (!root.view || !Settings.ready || root._initialized) return\n",
                        "        var v = root.state?.wallpaperView\n"
                        "        if (!v || !Settings.ready || root._initialized) return\n")
    text = text.replace("        var v = root.view\n        if (root.sticky)", "        if (root.sticky)")
    text = text.replace("    property int resIndex: -1\n", """    property int wallpaperResIndex: -1
    property int workshopResIndex: -1
    readonly property int resIndex: root.collection === "workshop" ? workshopResIndex : wallpaperResIndex

    function setResIndex(index) {
        if (root.collection === "workshop")
            root.workshopResIndex = index
        else
            root.wallpaperResIndex = index
    }
""")
    text = text.replace("        root.resIndex = root.resIndex + 1\n", "        root.setResIndex(root.resIndex + 1)\n")
    text = text.replace("            root.resIndex = -1\n", "            root.setResIndex(-1)\n")
    bar.write_text(text)


def build(source, output):
    picker = source / "ryoku/shell/ryogami/picker"
    ui = source / "ryoku/ui/Singletons"
    module = output / "qml/Ryoku/Ryogami"
    work = output / "build"
    module.mkdir(parents=True, exist_ok=True)
    work.mkdir(parents=True, exist_ok=True)

    qmake = shutil.which("qmake6") or shutil.which("qmake") or "/usr/lib/qt6/bin/qmake"
    binaries = Path(subprocess.check_output([qmake, "-query", "QT_HOST_BINS"], text=True).strip())
    qsb = binaries / "qsb"

    # These assets use the same resource locations as Ryoku's CMake build.
    resource = ET.Element("RCC")
    root = ET.SubElement(resource, "qresource", prefix="/")
    qml_resource = ET.SubElement(resource, "qresource", prefix="/qt/qml/Ryoku/Ryogami")
    for shader in sorted((picker / "shaders").glob("*")):
        if shader.suffix not in {".vert", ".frag"}:
            continue
        compiled = work / (shader.name + ".qsb")
        run(qsb, "--glsl", "330,300es", "-o", compiled, shader)
        ET.SubElement(root, "file", alias=f"shaders/{compiled.name}").text = str(compiled)
    qmldir = [f"module {MODULE}", "plugin visage_ryogami"]
    for file in sorted((picker / "qml").rglob("*")):
        if file.suffix not in {".qml", ".js", ".ttf"}:
            continue
        if file.suffix == ".ttf":
            ET.SubElement(qml_resource, "file", alias=f"fonts/{file.name}").text = str(file)
            (module / "fonts").mkdir(exist_ok=True)
            shutil.copyfile(file, module / "fonts" / file.name)
            continue
        shutil.copyfile(file, module / file.name)
        if file.suffix == ".qml":
            singleton = "singleton " if "pragma Singleton" in file.read_text() else ""
            qmldir.append(f"{singleton}{file.stem} 1.0 {file.name}")
    configure_picker_tabs(module)
    configure_picker_filters(module)
    brand = source / "ryoku/assets/brand/logo-mark-v2.png"
    ET.SubElement(qml_resource, "file", alias="brand/logo-mark.png").text = str(brand)
    (module / "brand").mkdir(exist_ok=True)
    shutil.copyfile(brand, module / "brand/logo-mark.png")
    ET.ElementTree(resource).write(work / "picker.qrc")
    (module / "qmldir").write_text("\n".join(qmldir) + "\n")
    ui_dest = output / "qml/Ryoku/Ui/Singletons"
    shutil.copytree(ui, ui_dest, dirs_exist_ok=True)
    (ui_dest / "Wm.qml").write_text("""pragma Singleton
import QtQuick
import Quickshell

QtObject {
    readonly property var workspaces: {
        try {
            return JSON.parse(Quickshell.env("VISAGE_RYOGAMI_CONTEXT")).workspaces ?? [];
        } catch (_) {
            return [];
        }
    }
}
""")
    shutil.copyfile(picker / "shell.qml", output / "shell.qml")
    for name in ("LICENSE", "NOTICE"):
        shutil.copyfile(picker / name, output / name)
    # The shell owns one picker process per open session. The original view and
    # keymap handle Escape and apply exactly as before.
    scope = module / "RyogamiShell.qml"
    scope.write_text(scope.read_text().replace("function onActiveChanged() { shell.reportState() }",
        "function onActiveChanged() { shell.reportState(); if (picker.active) quitGrace.stop(); else if (shell._startVisible) quitGrace.restart() }")
        .replace("    Picker { id: picker }", "    Picker { id: picker }\n    Timer { id: quitGrace; interval: 450; onTriggered: Qt.quit() }"))
    table = picker.parent / "daemon/settings_schema_table.go"
    (output / "schema.json").write_text(json.dumps(settings_schema(table.read_text())))

    native = work / "src"
    shutil.copytree(picker / "src", native, dirs_exist_ok=True)
    port_transport(native)
    render_node = native / "render/cardrendernode.cpp"
    render_node.write_text(render_node.read_text().replace(
        "    const QSize size = renderTarget()->pixelSize();",
        "    auto *target = renderTarget();\n    if (!cb || !target)\n        return;\n    const QSize size = target->pixelSize();",
    ))
    headers = sorted(f for f in native.rglob("*.h") if "tests" not in f.parts)
    sources = sorted(f for f in native.rglob("*.cpp") if "tests" not in f.parts and f.name != "gpudevices.cpp")
    # Only the manual GPU selector needs Vulkan development headers. Rendering
    # still uses the original QRhi implementation and Qt's automatic GPU choice.
    gpu = work / "gpu.cpp"
    gpu.write_text("""#include "gpudevices.h"
#include <QQmlEngine>

GpuDevices::GpuDevices(QObject *parent) : QObject(parent) {}
GpuDevices *GpuDevices::create(QQmlEngine *, QJSEngine *) { return new GpuDevices; }
QVariantList GpuDevices::devices() { return {}; }
""")
    names = SINGLETONS + TYPES
    by_name = {f.stem.lower(): f.name for f in headers}
    includes = "\n".join(f'#include "{by_name[name.lower()]}"' for name in names)
    register = "\n".join(
        f'        qmlRegisterSingletonType<{name}>(uri, 1, 0, "{name}", {name}::create);'
        for name in SINGLETONS
    )
    register += "\n" + "\n".join(
        f'        qmlRegisterType<{name}>(uri, 1, 0, "{name}");' for name in TYPES
    )
    plugin = work / "plugin.cpp"
    plugin.write_text(f"""#include <QQmlExtensionPlugin>
#include <QtQml>
{includes}

class VisageRyogamiPlugin : public QQmlExtensionPlugin {{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override {{
{register}
    }}
}};
#include "plugin.moc"
""")
    project = work / "picker.pro"

    def paths(items):
        return " ".join('"' + str(path) + '"' for path in items)

    project.write_text(f"""TEMPLATE = lib
CONFIG += plugin c++20
QT += quick multimedia network gui-private
TARGET = visage_ryogami
DESTDIR = "{module}"
INCLUDEPATH += {paths(sorted({f.parent for f in headers}))}
HEADERS += {paths(headers)}
SOURCES += {paths(sources + [gpu, plugin])}
RESOURCES += picker.qrc
""")
    run(qmake, project, cwd=work)
    run("make", f"-j{min(4, os.cpu_count() or 1)}", cwd=work)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.checkout.resolve(), args.output.resolve())
