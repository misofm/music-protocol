// Copyright (c) Miso Labs, Inc.
// SPDX-License-Identifier: Apache-2.0

module miso_music::recording;

use miso_music::composition::Composition;
use sui::{derived_object::{Self, claim}, event::emit};

// === Errors ===

const EUnauthorized: u64 = 0;

// === Structs ===

public struct Recording has key {
    id: UID,
    composition_id: ID,
}

public struct RecordingAdminCap has key, store {
    id: UID,
    recording_id: ID,
}

public struct RecordingAdminCapKey() has copy, drop, store;

// === Events ===

public struct RecordingCreatedEvent has copy, drop {
    recording_id: ID,
    recording_admin_cap_id: ID,
    composition_id: ID,
}

// === Method Aliases ===

public use fun recording_admin_cap_recording_id as RecordingAdminCap.recording_id;

// === Public Functions ===

public fun new(composition: &Composition, ctx: &mut TxContext): (Recording, RecordingAdminCap) {
    let composition_id = object::id(composition);
    let (recording, cap) = new_internal!(object::new(ctx), composition_id);
    emit(RecordingCreatedEvent {
        recording_id: object::id(&recording),
        recording_admin_cap_id: object::id(&cap),
        composition_id,
    });
    (recording, cap)
}

public fun share(self: Recording) {
    transfer::share_object(self);
}

// === View Functions ===

public fun composition_id(self: &Recording): ID {
    self.composition_id
}

public fun uid(self: &Recording): &UID {
    &self.id
}

public fun recording_admin_cap_recording_id(cap: &RecordingAdminCap): ID {
    cap.recording_id
}

// === Admin Functions ===

public fun uid_mut(self: &mut Recording, cap: &RecordingAdminCap): &mut UID {
    assert!(cap.recording_id == object::id(self), EUnauthorized);
    &mut self.id
}

// === Private Functions ===

macro fun new_internal($id: UID, $composition_id: ID): (Recording, RecordingAdminCap) {
    let mut recording = Recording { id: $id, composition_id: $composition_id };
    let cap = RecordingAdminCap {
        id: claim(&mut recording.id, RecordingAdminCapKey()),
        recording_id: object::id(&recording),
    };
    (recording, cap)
}

// === Test Functions ===

#[test_only]
public fun new_for_testing(
    composition_id: ID,
    ctx: &mut TxContext,
): (Recording, RecordingAdminCap) {
    new_internal!(object::new(ctx), composition_id)
}

#[test_only]
public fun derive_cap_address_for_testing(recording_id: ID): address {
    derived_object::derive_address(recording_id, RecordingAdminCapKey())
}

#[test_only]
public fun recording_created_fields_for_testing(event: &RecordingCreatedEvent): (ID, ID, ID) {
    let RecordingCreatedEvent { recording_id, recording_admin_cap_id, composition_id } = event;
    (*recording_id, *recording_admin_cap_id, *composition_id)
}
