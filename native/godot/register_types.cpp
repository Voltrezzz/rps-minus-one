#include "session.hpp"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

namespace {
void initialize(godot::ModuleInitializationLevel level) {
    if (level == godot::MODULE_INITIALIZATION_LEVEL_SCENE) {
        GDREGISTER_CLASS(MinusOneSession);
        GDREGISTER_CLASS(MinusOneEncounter);
        GDREGISTER_CLASS(MinusOneOnlineMatch);
    }
}

void terminate(godot::ModuleInitializationLevel) {
    // Each RefCounted instance owns its session. There is no global match.
}
} // namespace

extern "C" GDExtensionBool GDE_EXPORT minusone_library_init(
    GDExtensionInterfaceGetProcAddress get_proc,
    GDExtensionClassLibraryPtr library,
    GDExtensionInitialization* initialization
) {
    godot::GDExtensionBinding::InitObject binding(get_proc, library, initialization);
    binding.register_initializer(initialize);
    binding.register_terminator(terminate);
    binding.set_minimum_library_initialization_level(godot::MODULE_INITIALIZATION_LEVEL_SCENE);
    return binding.init();
}
