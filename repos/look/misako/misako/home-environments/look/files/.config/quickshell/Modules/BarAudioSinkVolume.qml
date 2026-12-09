import Quickshell
import Quickshell.Services.Pipewire
import ".."
import "../Components"
import "../Windows"

BorderBarModule {
    id: root
    property var _public: SharedVariables.sink = root
    property PwNodeAudio audio: Pipewire.defaultAudioSink?.audio ?? null


    icon: audio?.muted ? "volume_off" : "volume_up"

    LazyLoader {
        id: mixerLoader
        loading: false
        component: AudioMixerWindow {
            loader: mixerLoader
            output: true
        }
    }

    InteractArea {
        onLeftClick: { if (root.audio) root.audio.muted = !root.audio.muted }
        onRightClick: mixerLoader.active = !mixerLoader.active
    }
}
