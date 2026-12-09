import Quickshell
import Quickshell.Services.Pipewire
import ".."
import "../Components"
import "../Windows"

BorderBarModule {
    id: root
    property var _public: SharedVariables.source = root
    property PwNode source: Pipewire.defaultAudioSource;
    property PwNodeAudio audio: Pipewire.defaultAudioSource?.audio ?? null

    PwObjectTracker { objects: root.source ? [ root.source ] : [] }

    icon: audio?.muted ? "mic_off" : "mic"

    LazyLoader {
        id: mixerLoader
        loading: false
        component: AudioMixerWindow {
            loader: mixerLoader
            output: false
        }
    }

    InteractArea {
        onLeftClick: { if (root.audio) root.audio.muted = !root.audio.muted }
        onRightClick: mixerLoader.active = !mixerLoader.active
    }
}
