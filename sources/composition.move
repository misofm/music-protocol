// Copyright (c) Miso Labs, Inc.
// SPDX-License-Identifier: Apache-2.0

module miso_music::composition;

use sui::{derived_object::{Self, claim}, event::emit};

// === Errors ===

const EUnauthorized: u64 = 0;

// === Structs ===

public struct Composition has key {
    id: UID,
}

public struct CompositionAdminCap has key, store {
    id: UID,
    composition_id: ID,
}

public struct CompositionAdminCapKey() has copy, drop, store;

// === Events ===

public struct CompositionCreatedEvent has copy, drop {
    composition_id: ID,
    composition_admin_cap_id: ID,
}

// === Method Aliases ===

public use fun composition_admin_cap_composition_id as CompositionAdminCap.composition_id;

// === Public Functions ===

public fun new(ctx: &mut TxContext): (Composition, CompositionAdminCap) {
    let (composition, cap) = new_internal!(object::new(ctx));
    emit(CompositionCreatedEvent {
        composition_id: object::id(&composition),
        composition_admin_cap_id: object::id(&cap),
    });
    (composition, cap)
}

public fun share(self: Composition) {
    transfer::share_object(self);
}

// === View Functions ===

public fun uid(self: &Composition): &UID {
    &self.id
}

public fun composition_admin_cap_composition_id(cap: &CompositionAdminCap): ID {
    cap.composition_id
}

// === Admin Functions ===

public fun uid_mut(self: &mut Composition, cap: &CompositionAdminCap): &mut UID {
    assert!(cap.composition_id == object::id(self), EUnauthorized);
    &mut self.id
}

// === Private Functions ===

macro fun new_internal($id: UID): (Composition, CompositionAdminCap) {
    let mut composition = Composition { id: $id };
    let cap = CompositionAdminCap {
        id: claim(&mut composition.id, CompositionAdminCapKey()),
        composition_id: object::id(&composition),
    };
    (composition, cap)
}

// === Test Functions ===

#[test_only]
public fun new_for_testing(ctx: &mut TxContext): (Composition, CompositionAdminCap) {
    new_internal!(object::new(ctx))
}

#[test_only]
public fun derive_cap_address_for_testing(composition_id: ID): address {
    derived_object::derive_address(composition_id, CompositionAdminCapKey())
}

#[test_only]
public fun composition_created_fields_for_testing(event: &CompositionCreatedEvent): (ID, ID) {
    let CompositionCreatedEvent { composition_id, composition_admin_cap_id } = event;
    (*composition_id, *composition_admin_cap_id)
}
