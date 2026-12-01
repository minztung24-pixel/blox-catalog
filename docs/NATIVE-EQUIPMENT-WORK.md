# Native equipment work — 2026-12-01

User approved implementation after finishing the requirements list. Use existing native UI, metadata and authored assets; keep local previews reversible and preserve real inventory/replication updates. Do not spend Robux, roll, eat or drop real items during verification.

## Permanent shop and equipment

- Synchronize local Permanent ownership, Equip/Equipped, corner E and slot 2.
- Support native Dragon East/West variant selection, activation text and cleanup.
- Investigate native Magnet arms and Kitsune tails; do not invent missing models or transforms.
- Permanent Celestial 605 and Oni 606 need slot-2 support; distinct from physical 1428/1429 placeholders.

## Inventory and wardrobe

- Local favorites use native star/corner UI, with toggle off and restoration.
- Swords and Guns need native metadata, hotbar, skill panel, authored held/stowed appearance and switching.
- Add Wardrobe from original Accessory metadata, native Items actions and appearance resources.
- Preserve genuine ownership and server updates on reset/clear/close.

## Shop gift preview

Outer Shop gift selection/Store into Inventory currently unsupported. Any future preview must remain visibly distinguishable from a real purchase/gift; do not disguise it as platform payment confirmation.

## Fruit resources

Latest user observation: base Fruits lack models only for Oni, Magnet, Celestial, Dragon (East), Venom. Other fruits have models with mixed animation/VFX coverage. Fruit Skins remain a separate incomplete audit. Previous dated asset-load failures do not override this newer user observation.

Latest scope correction: physical Magnet and Dragon (East) remain missing; physical Oni, Celestial and Venom are optional low-priority finds. The user's latest list identifies missing motion on Control, Dragon, Dragon (West), Tiger and two skins, and missing FX on Kitsune, Bomb, Eagle, Phoenix, Dough and Magma. Creation is omitted from the latest list and stays unchanged. The bounded replicated-resource scan finds Magnet arms but no physical Magnet model; arms must not substitute for the fruit.

## v12.30 corrections

- Main Catalog owns the embedded Avatar/Weapons/Effects/Clones panel; one T toggle and outer navigation remain usable.
- Native Gift Server masking changes recipient rows only. Store remains visible. A separately observed Global tab keeps Store and its search placeholder.
- Blox avatar cosmetics preserve the native body, joints and Animate IDs. Repeated live Apply passed; every avatar/accessory fit and walking gait has not been exhaustively verified.
- Weapon ON/OFF, current-source reuse after scan invalidation, independent held Tools, model thumbnails, bounded 4.5-stud preview fit, alternating shoulder swings and OFF cleanup passed for the four reported FX models. Ten candidates were discovered; this is not complete weapon-model coverage.
- Weapon archive validates native exporter round trips and maintains a recoverable backup index. The focused regression covers a partial index write.
- Bomb/Eagle bind their verified EXPLODE marker to authored burst counts/delays. Control's existing motion also passed a live production-loader probe. Other reported motion/FX and missing models remain incomplete. No authored native attachment or unavailable asset is replaced with an invented one.
- See data/revision30-check-2026-12-01.json for sanitized runtime evidence and limits.

## v12.28 controls and Shop preview

- All Shop uses native Shop PRODUCT.ALL Fruit offerings, preserves manual entries, avoids duplicate ON additions and removes only its own contribution on OFF. It changes local inventory/cache, not server ownership, and does not equip the batch.
- T and Right Shift hide/show the panel and an open detail modal without losing selection; typing T in a focused text box is ignored. Refresh preserves scroll within the current view. Permanent cards show Equip/Equipped for local selections.
- Gift preview resolves native giftable products and atlas sprites through cached Shop and ItemConfig. EXP, Fragments, Products, game passes and Simulation Data use the same guarded local checkout. Non-giftable and unknown products fail closed; native current flags mark Instant Mastery, Respawn Bosses and Change Race non-giftable. Store into Inventory is not implemented by this preview.
- Checkout remains visibly labeled as a local simulation. No real purchase, gift, stat increase or game-pass grant is performed.

## v12.29 Visualizer port

- Ported the user's Avatar, Community/Aura motion packs, complete local clone/companion controls and decorative titles into an isolated dark-purple Avatar panel. Original repository and unrelated startup files remain unchanged.
- Gift hiding targets native GiftWindow recipient/search controls and restores visibility. B returns to Catalog; T/Right Shift tracks the active panel.
- Loaded-source weapon previews create their own Tool and optional native metadata hotbar entry; they do not reuse Fruits. Native slot layout is restored after cleanup. All preview geometry has executable objects/component tags stripped.
- Custom motion bundle IDs require all seven catalog animation types and resolve playable clip IDs through the existing avatar resolver. Native holding animation preserves the physical Fruit arm pose without changing Grip; readiness requires a loaded clip.
- Separate Blox-only Auto Execute bootstrap honors saved OFF and duplicate guards. It must be installed independently of the original visualizer bootstrap.
- Porting visual controls does not complete authored equipment stow poses, native cosmetic ability attachments, missing fruit/skin models or their model-specific idle/VFX resources.

## Verification requirements

- Add focused regressions for native state restoration, favorite actions, category generation and missing-metadata fallback.
- Run Python builder checks and Luau/Studio tests where available.
- Record separately what was verified in a live client, what passed a fixture, and what remains unavailable.

## Implemented in v12.27

- Eight categories/440 records, including 89 native Wardrobe accessories.
- Native local favorite toggle, ownership/equipped fields and restoration.
- Guarded native Fruit Shop Equip and legacy Items fruit switching for tracked local Permanents.
- Permanent Celestial/Oni slot 2; metadata-only Swords slot 3 and Guns slot 4; original Tools preserved.
- Dragon variant forwarding uses the native DevilFruit/Tool DragonType attributes, native slot-2 icon updates and activation notification renderer.
- Five focused Client Play suites and eight Python builder checks passed.
- Live UI/cache verification passed for seven behaviors, including both Dragon variants and restoration. All 41 normal sword movesets and 14 guns passed the separate disabled metadata hotbar sweep; one non-moveset admin Tool is excluded.

Still incomplete: held/stowed appearance for missing equipment, wardrobe appearance mounting, Magnet arms/Kitsune tails, missing base fruit/skin models and motion. Native normal Preview supplied a Bazooka model but not the separately authored equipped/stowed pose data. No replacement assets or arbitrary native-looking grip are claimed complete.
