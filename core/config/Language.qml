pragma Singleton

import Quickshell
import "Translations.js" as Translations

Singleton {
    readonly property string code: Config.appearance.get("interface.language", "ru")

    function text(source) {
        const entry = Translations.messages[source];
        return (entry && entry[code]) || source;
    }

    function select(language) {
        if (["ru", "en", "uk"].includes(language)) {
            Config.appearance.set("interface.language", language);
            Config.appearance.save();
        }
    }
}
