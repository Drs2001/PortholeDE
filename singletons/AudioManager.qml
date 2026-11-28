pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    readonly property var nodes: Pipewire.nodes.values.reduce((acc, node) => {
        if (!node.isStream) {
            if (node.isSink)
                acc.sinks.push(node);
            else if (node.audio)
                acc.sources.push(node);
        }
        else{
            if(node.audio){
                acc.programs.push(node)
            }
        }
        return acc;
    }, {
        sources: [],
        sinks: [],
        programs: []
    })

    readonly property list<PwNode> sinks: nodes.sinks // A list of hardware devices that can output audio
    readonly property list<PwNode> sources: nodes.sources // A list of hardware devices that can input audio
    // Microphones and other capture devices (excludes filter/loopback nodes that also carry audio).
    readonly property list<PwNode> inputDevices: sources.filter(
        node => (node.properties["media.class"] ?? "").startsWith("Audio/Source")
    )
    readonly property list<PwNode> programs: nodes.programs // A list of programs with a audio stream, either outputting audio or inputing
    readonly property list<PwNode> outputPrograms: programs.filter( // List of programs outputting audio
        node => node.properties["media.class"]?.includes("Stream/Output/Audio")
    )

    property string volumeIcon: "\ueee8"
    property real volumeLevel: 0.0
    property string volumePercentage: ""
    property PwNode sink: Pipewire.defaultAudioSink
    // Default microphone. Bound directly (no polling) — PwObjectTracker keeps its audio props live.
    property PwNode source: Pipewire.defaultAudioSource
    readonly property real micVolume: source?.audio ? source.audio.volume : 0
    readonly property bool micMuted: source?.audio ? source.audio.muted : true
    readonly property string micIcon: String.fromCodePoint(micMuted || micVolume === 0 ? 0xF036D : 0xF036C) // mdi microphone(-off)
    // property real currentVolume: sink ? sink.audio.volume : 0

    // Function to update the audio icon based on current audio levels
    function updateIcon(){
        if(sink){
            if(sink.audio.muted){
                volumeIcon = "\ueee8"
            }
            else if(sink.audio.volume > 0.66){
                volumeIcon = "\uf028"
            }
            else if(sink.audio.volume > 0.33){
                volumeIcon = "\uf027"
            }
            else if(sink.audio.volume > 0){
                volumeIcon = "\uf026"
            }
            else{
                volumeIcon = "\ueee8"
            }
        }
    }

    function updateVolumeLevel(){
        if(sink){
            volumeLevel = sink.audio.volume
        }
    }

    function updateVolumePercentage(){
        if(sink){
            volumePercentage = (Math.round(volumeLevel * 100)) + "%"
        }
    }

    // sets the volume level of the current output device
    function setVolume(newVolume: real): void {
        if (sink?.ready && sink?.audio) {
            sink.audio.muted = false;

            // We currently use execDetached as setting the volume doesnt always work through the api, specifically for some bluetooth devices.
            // Using the wireplumber command is more reliable
            // sink.audio.volume = Math.max(0, Math.min(1.5, newVolume)); may switch back in future update if it becomes more reliable
            Quickshell.execDetached({
                    command: ["wpctl", "set-volume", "@DEFAULT_SINK@", Math.max(0, Math.min(1.5, newVolume))]
            });
        }
    }

    function toggleSinkMute(): void {
        if (sink?.ready && sink?.audio) {
            sink.audio.muted = !sink.audio.muted;
        }
    }

    function setDefaultSink(newSink: PwNode): void {
        Pipewire.preferredDefaultAudioSink = newSink
    }

    function setDefaultSource(newSource: PwNode): void {
        Pipewire.preferredDefaultAudioSource = newSource
    }

    // Same approach as setVolume: wpctl is more reliable than the API for some (Bluetooth) devices.
    function setMicVolume(newVolume: real): void {
        if (source?.ready && source?.audio) {
            source.audio.muted = false
            Quickshell.execDetached({
                command: ["wpctl", "set-volume", "@DEFAULT_SOURCE@", Math.max(0, Math.min(1.5, newVolume))]
            })
        }
    }

    function toggleMicMute(): void {
        if (source?.ready && source?.audio) {
            source.audio.muted = !source.audio.muted
        }
    }

    // Timer to poll current audio levels
    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            updateIcon()
            updateVolumeLevel()
            updateVolumePercentage()
        }
    }

    PwObjectTracker {
        id: sinkTracker
        objects: [...root.sinks, ...root.sources, ...root.programs, root.sink, root.source].filter(n => n)
    }
}