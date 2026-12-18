import Map "mo:core/Map";
import Nat "mo:core/Nat";
import OrderPkg "mo:core/Order";
import Text "mo:core/Text";
import Test "mo:pkg/test/test";
import ORM "mo:pkg/orm/orm";

module {
  public type User = {
    id : Text;
    email : Text;
    name : Text;
    role : Text;
    createdAt : Int;
  };

  public type Order = {
    id : Text;
    userId : Text;
    amount : Nat;
    status : Text;
    createdAt : Int;
  };

  public type NewUser = {
    id : Text;
    email : Text;
    name : Text;
    role : Text;
    status : Text;
    createdAt : Int;
  };

  public func run() : ?Text {
    // 1. Configure User Table with declarative schema helpers
    let userTable = ORM.createTable<User>(ORM.config("users", func(u : User) : Text { u.id }, [
      ORM.unique("email", func(u : User) : Text { u.email }),
      ORM.index("role", func(u : User) : Text { u.role }),
    ]));

    // 2. Configure Order Table with Foreign Key Index
    let orderTable = ORM.createTable<Order>(ORM.config("orders", func(o : Order) : Text { o.id }, [
      ORM.foreignKey("userId", func(o : Order) : Text { o.userId }),
      ORM.index("status", func(o : Order) : Text { o.status }),
    ]));

    // Test Insert & Exists
    let alice : User = { id = "u-alice"; email = "alice@example.com"; name = "Alice"; role = "member"; createdAt = 1000 };
    let bob : User = { id = "u-bob"; email = "bob@example.com"; name = "Bob"; role = "member"; createdAt = 2000 };

    switch (userTable.insert(alice)) { case (#ok(_)) {}; case (#err(e)) return ?("alice insert: " # e) };
    switch (userTable.insert(bob)) { case (#ok(_)) {}; case (#err(e)) return ?("bob insert: " # e) };

    switch (Test.assertTrue(userTable.count() == 2)) { case (?e) return ?e; case (null) {} };
    switch (Test.assertTrue(userTable.exists("u-alice"))) { case (?e) return ?e; case (null) {} };
    switch (Test.assertTrue(not userTable.exists("u-ghost"))) { case (?e) return ?e; case (null) {} };

    // Unique Constraint
    let imposter : User = { id = "u-imp"; email = "alice@example.com"; name = "Imp"; role = "member"; createdAt = 3000 };
    switch (userTable.insert(imposter)) {
      case (#ok(_)) return ?("unique constraint failed to reject duplicate email");
      case (#err(_)) {};
    };

    // Upsert (update existing & insert new)
    let updatedAlice : User = { id = "u-alice"; email = "alice@example.com"; name = "Alice Wonder"; role = "admin"; createdAt = 1000 };
    switch (userTable.upsert(updatedAlice)) { case (#ok(_)) {}; case (#err(e)) return ?("upsert update: " # e) };
    switch (Test.assertTrue(userTable.count() == 2)) { case (?e) return ?e; case (null) {} };
    switch (userTable.findById("u-alice")) {
      case (?u) { switch (Test.assertTrue(u.name == "Alice Wonder")) { case (?e) return ?e; case (null) {} } };
      case (null) return ?("alice not found after upsert");
    };

    // Atomic Batch Insert with Rollback on Collision
    let charlie : User = { id = "u-charlie"; email = "charlie@example.com"; name = "Charlie"; role = "member"; createdAt = 3000 };
    let collideBob : User = { id = "u-collide"; email = "bob@example.com"; name = "Collide"; role = "member"; createdAt = 3100 };
    switch (userTable.insertMany([charlie, collideBob])) {
      case (#ok(_)) return ?("insertMany should have failed due to duplicate email");
      case (#err(_)) {
        // Rollback check: charlie must NOT be in the table
        switch (Test.assertTrue(not userTable.exists("u-charlie"))) { case (?e) return ?e; case (null) {} };
      };
    };

    // 3NF Relations: Orders & Users
    let o1 : Order = { id = "o-1"; userId = "u-alice"; amount = 100; status = "completed"; createdAt = 1010 };
    let o2 : Order = { id = "o-2"; userId = "u-alice"; amount = 250; status = "pending"; createdAt = 1020 };
    let o3 : Order = { id = "o-3"; userId = "u-bob"; amount = 50; status = "completed"; createdAt = 2010 };
    switch (orderTable.insertMany([o1, o2, o3])) { case (#ok(_)) {}; case (#err(e)) return ?("order insertMany: " # e) };

    // hasMany & belongsTo
    let aliceOrders = ORM.hasMany<User, Order>(alice, func(u : User) : Text { u.id }, orderTable, "userId");
    switch (Test.assertTrue(aliceOrders.size() == 2)) { case (?e) return ?e; case (null) {} };

    switch (ORM.belongsTo<Order, User>(o1, func(o : Order) : Text { o.userId }, userTable)) {
      case (?parent) { switch (Test.assertTrue(parent.id == "u-alice")) { case (?e) return ?e; case (null) {} } };
      case (null) return ?("belongsTo failed for o1");
    };

    // Referential Integrity Validation
    let validOrder : Order = { id = "o-4"; userId = "u-bob"; amount = 75; status = "pending"; createdAt = 2020 };
    let orphanOrder : Order = { id = "o-5"; userId = "u-unknown"; amount = 99; status = "pending"; createdAt = 2030 };
    switch (ORM.validateForeignKey<Order, User>(validOrder, func(o : Order) : Text { o.userId }, userTable)) {
      case (#ok(_)) {}; case (#err(e)) return ?("valid fk failed: " # e);
    };
    switch (ORM.validateForeignKey<Order, User>(orphanOrder, func(o : Order) : Text { o.userId }, userTable)) {
      case (#ok(_)) return ?("orphan fk should have failed");
      case (#err(_)) {};
    };

    // Query Builder with where + orderBy + skip + take + paginate
    let qResult = orderTable.builder()
      .where(func(o : Order) : Bool { o.amount >= 50 })
      .orderBy(func(a : Order, b : Order) : Bool { a.amount > b.amount })
      .skip(1)
      .take(1)
      .toArray();
    switch (Test.assertTrue(qResult.size() == 1)) { case (?e) return ?e; case (null) {} };
    switch (Test.assertTrue(qResult[0].id == "o-1")) { case (?e) return ?e; case (null) {} }; // second highest (100)

    // Restrict Delete (Alice has orders, delete must fail)
    switch (ORM.deleteRestrict<User, Order>(userTable, "u-alice", orderTable, "userId")) {
      case (#ok(_)) return ?("deleteRestrict should have blocked deleting alice");
      case (#err(_)) {};
    };

    // Cascade Delete (Deleting Alice cascades to her 2 orders)
    switch (ORM.deleteCascade<User, Order>(userTable, "u-alice", orderTable, "userId", func(o : Order) : Text { o.id })) {
      case (#ok(deletedOrders)) {
        switch (Test.assertTrue(deletedOrders == 2)) { case (?e) return ?e; case (null) {} };
        switch (Test.assertTrue(not userTable.exists("u-alice"))) { case (?e) return ?e; case (null) {} };
        switch (Test.assertTrue(orderTable.count() == 1)) { case (?e) return ?e; case (null) {} }; // only o3 left
      };
      case (#err(e)) return ?("deleteCascade failed: " # e);
    };

    // Persistent TableState testing (Zero-Serialization EOP)
    let persistentState = userTable.getState();
    let reloadedTable = ORM.createTableFromState<User>(
      ORM.config("users_reloaded", func(u : User) : Text { u.id }, [
        ORM.index("role", func(u : User) : Text { u.role }),
      ]),
      persistentState,
    );
    switch (Test.assertTrue(reloadedTable.count() == userTable.count())) { case (?e) return ?e; case (null) {} };

    // Canister Upgrade fromArray Restoration
    let restoredConfig = ORM.config<Order>("orders_restored", func(o : Order) : Text { o.id }, [
      ORM.foreignKey("userId", func(o : Order) : Text { o.userId }),
    ]);
    switch (ORM.fromArray<Order>(restoredConfig, orderTable.all())) {
      case (#ok(restoredTable)) {
        switch (Test.assertTrue(restoredTable.count() == 1)) { case (?e) return ?e; case (null) {} };
      };
      case (#err(e)) return ?("fromArray restoration failed: " # e);
    };

    // Schema Migration (User v1 -> NewUser v2)
    let newUserConfig = ORM.config<NewUser>("users_v2", func(u : NewUser) : Text { u.id }, [
      ORM.unique("email", func(u : NewUser) : Text { u.email }),
    ]);
    switch (ORM.migrate<User, NewUser>(userTable, newUserConfig, func(old : User) : NewUser {
      { id = old.id; email = old.email; name = old.name; role = old.role; status = "active"; createdAt = old.createdAt };
    })) {
      case (#ok(v2Table)) {
        switch (Test.assertTrue(v2Table.count() == userTable.count())) { case (?e) return ?e; case (null) {} };
      };
      case (#err(e)) return ?("migrate failed: " # e);
    };

    // --- Advanced FalconORM Features (mo:core 2.7.1) ---
    let advTable = ORM.createTable<Order>(ORM.config("adv_orders", func(o : Order) : Text { o.id }, [
      ORM.foreignKey("userId", func(o : Order) : Text { o.userId }),
      ORM.index("status", func(o : Order) : Text { o.status }),
    ]));
    let a1 : Order = { id = "a-1"; userId = "u-1"; amount = 100; status = "paid"; createdAt = 10 };
    let a2 : Order = { id = "a-2"; userId = "u-1"; amount = 300; status = "paid"; createdAt = 20 };
    let a3 : Order = { id = "a-3"; userId = "u-2"; amount = 200; status = "pending"; createdAt = 30 };
    let a4 : Order = { id = "a-4"; userId = "u-2"; amount = 400; status = "pending"; createdAt = 40 };
    switch (advTable.insertMany([a1, a2, a3, a4])) {
      case (#ok(_)) {};
      case (#err(e)) return ?("adv insertMany failed: " # e);
    };

    // queryByIndex + orderByCmp + paginate
    let u1Page = advTable.queryByIndex("userId", "u-1")
      .orderByCmp(func(x : Order, y : Order) : OrderPkg.Order { Nat.compare(y.amount, x.amount) })
      .paginate(0, 1);
    switch (Test.assertTrue(u1Page.total == 2 and u1Page.hasMore and u1Page.items[0].id == "a-2")) {
      case (?e) return ?e; case (null) {};
    };

    // Aggregations: sum, minBy, maxBy, any, allMatch, last, exists
    let paidQuery = advTable.queryByIndex("status", "paid");
    switch (Test.assertTrue(paidQuery.sum(func(o : Order) : Nat { o.amount }) == 400)) {
      case (?e) return ?e; case (null) {};
    };
    switch (Test.assertTrue(paidQuery.any(func(o : Order) : Bool { o.amount == 300 }))) {
      case (?e) return ?e; case (null) {};
    };
    switch (Test.assertTrue(paidQuery.allMatch(func(o : Order) : Bool { o.status == "paid" }))) {
      case (?e) return ?e; case (null) {};
    };
    switch (advTable.builder().minBy(func(x : Order, y : Order) : OrderPkg.Order { Nat.compare(x.amount, y.amount) })) {
      case (?minOrder) { switch (Test.assertTrue(minOrder.amount == 100)) { case (?e) return ?e; case (null) {} } };
      case (null) return ?("minBy returned null");
    };
    switch (advTable.builder().maxBy(func(x : Order, y : Order) : OrderPkg.Order { Nat.compare(x.amount, y.amount) })) {
      case (?maxOrder) { switch (Test.assertTrue(maxOrder.amount == 400)) { case (?e) return ?e; case (null) {} } };
      case (null) return ?("maxBy returned null");
    };

    // distinctBy + groupBy + pluck
    let distinctUsers = advTable.builder().distinctBy(func(o : Order) : Text { o.userId }).count();
    switch (Test.assertTrue(distinctUsers == 2)) { case (?e) return ?e; case (null) {} };
    let groups = advTable.builder().groupBy(func(o : Order) : Text { o.status });
    switch (groups.get(Text.compare, "pending")) {
      case (?arr) { switch (Test.assertTrue(arr.size() == 2)) { case (?e) return ?e; case (null) {} } };
      case (null) return ?("groupBy missing pending");
    };
    let ids = advTable.queryByIndex("userId", "u-1").pluck(func(o : Order) : Text { o.id });
    switch (Test.assertTrue(ids.size() == 2)) { case (?e) return ?e; case (null) {} };

    // findManyByIds + countWhere + updateMany + deleteWhere + clear
    let batch = advTable.findManyByIds(["a-1", "a-4", "missing"]);
    switch (Test.assertTrue(batch.size() == 2)) { case (?e) return ?e; case (null) {} };
    switch (Test.assertTrue(advTable.countWhere(func(o : Order) : Bool { o.amount >= 200 }) == 3)) {
      case (?e) return ?e; case (null) {};
    };
    switch (advTable.updateMany(
      func(o : Order) : Bool { o.status == "pending" },
      func(o : Order) : Order { { id = o.id; userId = o.userId; amount = o.amount; status = "paid"; createdAt = o.createdAt } },
    )) {
      case (#ok(updated)) { switch (Test.assertTrue(updated == 2)) { case (?e) return ?e; case (null) {} } };
      case (#err(e)) return ?("updateMany failed: " # e);
    };
    switch (Test.assertTrue(advTable.queryByIndex("status", "paid").count() == 4)) {
      case (?e) return ?e; case (null) {};
    };
    switch (advTable.deleteWhere(func(o : Order) : Bool { o.amount < 250 })) {
      case (#ok(deleted)) { switch (Test.assertTrue(deleted == 2)) { case (?e) return ?e; case (null) {} } };
      case (#err(e)) return ?("deleteWhere failed: " # e);
    };
    switch (Test.assertTrue(advTable.count() == 2)) { case (?e) return ?e; case (null) {} };
    advTable.clear();
    switch (Test.assertTrue(advTable.count() == 0 and advTable.queryByIndex("status", "paid").isEmpty())) {
      case (?e) return ?e; case (null) {};
    };

    null;
  };
};
