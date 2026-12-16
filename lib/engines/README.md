# Engines

The registry is `engine_registry.dart`. It opens an activity for one of the
four PDF engines: `pop_catch`, `thaloob_run`, `wasl_magic`, `sound_trail`.

`search_discover` and `drag_build` stay deferred. A pack that names them is
rejected.

The games that play those engines load their letters, targets and words from
a content pack. The default pack is the Fatha journey. See
`docs/stage5_engines_and_packs.md`.
