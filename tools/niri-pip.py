"""Stream a single Niri PiP window to the local shell overlay."""

import base64
import signal
import sys

import gi

gi.require_version("Gst", "1.0")
from gi.repository import Gio, GLib, GLibUnix, Gst

CAST = "org.gnome.Mutter.ScreenCast"
CAST_PATH = "/org/gnome/Mutter/ScreenCast"


def frame_pipeline(source):
    return Gst.parse_launch(
        f"{source} ! video/x-raw ! queue leaky=downstream max-size-buffers=2 ! "
        "videoconvert ! videorate drop-only=true ! video/x-raw,framerate=24/1 ! "
        "videoscale add-borders=true ! video/x-raw,width=480,height=270,pixel-aspect-ratio=1/1 ! "
        "jpegenc quality=73 ! appsink name=frames emit-signals=true max-buffers=1 drop=true sync=false"
    )


def run(window_id):
    Gst.init(None)
    loop = GLib.MainLoop()
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    pipeline = None
    watchdog = 0
    failure = ""

    def call(path, interface, method, parameters=None, signature=None):
        reply_type = GLib.VariantType.new(signature) if signature else None
        return bus.call_sync(CAST, path, interface, method, parameters, reply_type,
                             Gio.DBusCallFlags.NONE, 2500, None)

    def close(*_args):
        loop.quit()
        return GLib.SOURCE_REMOVE

    def fail(message):
        nonlocal failure
        failure = str(message)
        close()

    def frame(sink):
        nonlocal watchdog
        sample = sink.emit("pull-sample")
        if not sample:
            return Gst.FlowReturn.EOS
        if watchdog:
            source, watchdog = watchdog, 0
            GLib.source_remove(source)
        buffer = sample.get_buffer()
        try:
            sys.stdout.buffer.write(base64.b64encode(buffer.extract_dup(0, buffer.get_size())) + b"\n")
            sys.stdout.buffer.flush()
        except BrokenPipeError:
            close()
            return Gst.FlowReturn.FLUSHING
        return Gst.FlowReturn.OK

    def stream_ready(_bus, _sender, _path, _interface, _signal, args):
        nonlocal pipeline
        if pipeline is not None:
            return
        node, = args.unpack()
        try:
            pipeline = frame_pipeline(f'pipewiresrc path={node} client-name="Visage Picture-in-Picture"')
            pipeline.get_by_name("frames").connect("new-sample", frame)
            messages = pipeline.get_bus()
            messages.add_signal_watch()
            messages.connect("message::error", lambda _bus, event: fail(event.parse_error()[0]))
            messages.connect("message::eos", close)
            if pipeline.set_state(Gst.State.PLAYING) == Gst.StateChangeReturn.FAILURE:
                fail("could not start the PipeWire stream")
        except GLib.Error as error:
            fail(error)

    session, = call(CAST_PATH, CAST, "CreateSession", GLib.Variant("(a{sv})", ({},)), "(o)").unpack()
    try:
        properties = {"window-id": GLib.Variant("t", window_id)}
        stream, = call(session, CAST + ".Session", "RecordWindow",
                       GLib.Variant("(a{sv})", (properties,)), "(o)").unpack()
        bus.signal_subscribe(CAST, CAST + ".Stream", "PipeWireStreamAdded", stream,
                             None, Gio.DBusSignalFlags.NONE, stream_ready)
        bus.signal_subscribe(CAST, CAST + ".Session", "Closed", session,
                             None, Gio.DBusSignalFlags.NONE, close)
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, close, None)
        GLibUnix.fd_add_full(GLib.PRIORITY_DEFAULT, sys.stdin.fileno(), GLib.IO_HUP | GLib.IO_ERR, close, None)

        def timed_out():
            nonlocal watchdog
            watchdog = 0
            fail("Niri did not provide a PiP stream")
            return GLib.SOURCE_REMOVE

        watchdog = GLib.timeout_add_seconds(6, timed_out)
        call(session, CAST + ".Session", "Start")
        loop.run()
    finally:
        if watchdog:
            GLib.source_remove(watchdog)
        if pipeline is not None:
            pipeline.set_state(Gst.State.NULL)
        try:
            call(session, CAST + ".Session", "Stop")
        except GLib.Error:
            pass
    if failure:
        raise RuntimeError(failure)


if __name__ == "__main__":
    try:
        if len(sys.argv) != 2 or not 0 < int(sys.argv[1]) < 2**64:
            raise ValueError("Missing Niri PiP window ID")
        run(int(sys.argv[1]))
    except (GLib.Error, RuntimeError, ValueError) as error:
        sys.exit(f"PiP: {error}")
