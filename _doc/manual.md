---
title: Manual
excerpt: WurstScript language reference with examples for Jass and Lua maps.
date: 2024-02-09
icon:
  name: icon_info
color: blue
redirect_from:
  - /WurstScript/manual/
---

## Introduction

### About

**WurstScript** is a statically typed, object-oriented language for Warcraft III maps. The compiler generates Jass or Lua, depending on your project settings and target game version. *Wurst* (/vʊʁst/) is German for sausage.

New to Wurst? Start with the [beginner’s guide](/wurstbeginner.html).
For a quick reference, jump to [loops](#loops), [packages](#packages), [classes](#classes), [generics](#generics), [closures](#lambdas-and-closures), [compile-time execution](#compiletime-execution) or [unit tests](#automated-unit-tests).

Examples starting with `package` belong in a matching file under `wurst/`. Put declarations such as classes and functions at package level. Put standalone statements in a function or an `init` block. Examples with multiple packages show a separate file for each package.

### Values and Types

Every variable has a type known at compile time. Wurst checks assignments even when it infers the type from the initial value.

```wurst
boolean ready = true
int count = 1337
real radius = 3.14
string greeting = "Hello Wurst!"

// int invalidCount = "no"    // a string cannot be assigned to an int
// string invalidText = count // use count.toString() to convert it
```

An `int` is a signed 32-bit integer. Use `div` for integer division (`7 div 2` is `3`) and `/` for real division (`7 / 2` is `3.5`). Convert before multiplying if the product could overflow, as in `price.toReal() * quantity`. Converting the product afterwards cannot recover lost digits.

Warcraft III defines *handle types* such as `unit`, `group`, `timer`, `effect` and `player` in `common.j`. The [standard library reference](/stdlib/ref/) lists wrappers and extension functions for these types.
There is also the Jass `code` type for function references, which is covered in
[Interfacing with Jass](#interfacing-with-jass-code-boolexpr-and-filters-a-mini-jass-101).

### Syntax

Indent the body of a block one level. Use four spaces or one tab consistently. Mixing the two can produce a compiler warning.

```wurst
function announce(boolean ready)
    if ready
        print("Ready")
    print("Checked") // runs regardless of the condition
```

A newline ends a statement with the following exceptions.

- A newline is ignored if the line ends with `(` or `[`
- A newline is ignored before a line beginning with `)`, `]`, `.`, `..`, or `begin`
- A newline is ignored before or after `,`, `+`, `*`, `-`, `div`, `/`, `mod`, `%`, `and`, `or`, `?` or `:`

For example, you can break a long call after a comma or start a new line with a method call.
```wurst
function moveUnit(unit u, real x, real y)
    u..setX(x)
        ..setY(y)

function resetUnit(unit u)
    moveUnit(u, 0.,
        0.)
```

### Basics

A **package** groups declarations. **Imports** make public names from other packages available. An **init** block runs at map startup.

Save this example as `wurst/HelloWurst.wurst`.

```wurst
package HelloWurst

init
    print("Hello Wurst!")
```

The map displays “Hello Wurst!” at startup. The [standard Wurst package](#the-special-wurst-package) already exports `Printing`, so you can call `print` directly.

For projects that mix Wurst and existing Jass code, see the [legacy map guide](/tutorials/legacymaps.html).

### Functions

Declare a function with its name and a list of parameters in parentheses. Add `returns` followed by a type if the function produces a value.

```wurst
function larger(int a, int b) returns int
    if a > b
        return a
    return b

function printMax(int a, int b)
    print(larger(a, b))

init
    printMax(3, 5) // prints 5
```

### Variables

Declare globals at package level and locals inside a function or block. Assign a local variable before reading it.

Use `let` or `constant` for a binding that stays fixed. Use `var` for a mutable variable with an inferred type, or write its type explicitly.

```wurst
constant STARTING_SCORE = 5
let BONUS = 25
constant real MULTIPLIER = 1.5
int array scores
int array prizes = [10, 20, 30]
constant LABELS = ["A", "B", "C"]

function award(int playerIndex, int rank)
    var points = STARTING_SCORE
    if rank >= 0 and rank < prizes.length
        points += prizes[rank]
    scores[playerIndex] += points
```
Array indices start at zero. For an array with an initializer, `.length` gives the initial number of entries. Writing another entry does not increase it. Here the last initialized entry is `prizes[2]`.

Use `for i = 0 to prizes.length - 1` to visit all three entries. The upper bound is inclusive.

### Expressions

The following notation summarizes common expression forms. Square brackets after a variable name select an array element.
```text
Expr ::=
      Expr + Expr       // addition
    | Expr - Expr       // subtraction
    | Expr * Expr       // multiplication
    | Expr / Expr       // real division
    | Expr div Expr     // integer division
    | Expr % Expr       // real modulo
    | Expr mod Expr     // integer modulo
    | Expr and Expr     // boolean and
    | Expr or Expr      // boolean or
    | Expr ? Expr : Expr // Conditional expression / ternary operator
    | Expr < Expr       // smaller than
    | Expr <= Expr      // smaller or equal than
    | Expr > Expr       // greater than
    | Expr >= Expr      // greater than or equal
    | Expr == Expr      // equal
    | Expr != Expr      // unequal
    | - Expr            // unary minus
    | not Expr          // invert expression
    | IDENTIFIER                    // variable access
    | IDENTIFIER[Expr]              // array access
    | IDENTIFIER(Expr, Expr, ...)   // function call
    | Expr . IDENTIFIER             // member variable
    | Expr . IDENTIFIER(Expr, Expr, ...)    // member function
    | Expr .. IDENTIFIER(Expr, Expr, ...)   // member function, same as single dot
                                            // but returns the receiver type
    | Expr ?. IDENTIFIER            // null-safe member variable access
    | Expr ?. IDENTIFIER(Expr, Expr, ...)   // null-safe member function call
    | new IDENTIFIER(Expr, Expr, ...)       // constructor call
    | Expr castTo Type              // casting
    | Expr instanceof Type          // instance checking
    | begin                         // statement block used as an expression
        Statements
        end // statement expr
    | (param1, param2, ...) -> Expr  // anonymous function
    | (Expr)                        // parentheses
```


An identifier starts with a letter or underscore and can also contain digits after the first character. Names starting with `__wurst` are reserved. See [generic functions](#generic-functions) for calls with type arguments.

`and` and `or` short-circuit. For example, `u != null and u.isAlive()` skips the second call when `u` is null.

### Cascade operator

The cascade operator `..` returns the receiver after a method call. You can chain several calls on the same object. Here `cond` and `action` are functions you supply.

```wurst
CreateTrigger()
    ..registerAnyUnitEvent(EVENT_PLAYER_UNIT_ISSUED_ORDER)
    ..addCondition(Condition(function cond))
    ..addAction(function action)
```

Without `..`, you can store the trigger in a local variable and make the same calls.

```wurst
let temp = CreateTrigger()
temp.registerAnyUnitEvent(EVENT_PLAYER_UNIT_ISSUED_ORDER)
temp.addCondition(Condition(function cond))
temp.addAction(function action)
```

### Null-safe operator

The null-safe operator `?.` accesses a member only when the receiver is not `null`.
The receiver is evaluated exactly once. If it is `null`, the access is skipped entirely. For a method call, this means the arguments are not evaluated either, and the result of the whole expression is `null`.

```wurst
u?.kill()                    // only kills the unit if u is not null
let owner = u?.getOwner()    // null if u is null
if a?.next?.next == null     // accesses chain naturally
    ...
```

The first line has the same effect as this explicit check.

```wurst
if u != null
    u.kill()
```

- The receiver must be of a type that can actually be `null` (classes, interfaces, strings, handles, ...). Using `?.` on an `int` or via a static type reference is a compile error.
- If the accessed member's type cannot represent `null` (e.g. `int`, `real`, `boolean`), the result may not be used as a value. A call like `a?.getCount()` is only allowed as a standalone statement that discards the result. Use an explicit `if a != null` check when you need such a value.
- `?.` cannot be used as an assignment target (`a?.x = 5` is invalid) and cannot be combined with array member access.

### Conditional operator

In `condition ? ifTrue : ifFalse`, Wurst evaluates the condition and only the selected branch. Both branches must produce values that are valid where the result is used.

```wurst
// handle the special case of one enemy left:
let enemyCount = n + " " + (n == 1 ? "enemy" : "enemies")
```

### Statements

A statement performs an action, such as assigning a value, calling a function, destroying an object with `destroy` or choosing what runs next.

### If Statement
The if statement is a conditional control structure that executes certain parts of code when a condition is met.
An optional **else** case can be provided to also handle false results.
```wurst
function compare(int x, int y)
    if x > y
        print("x is greater than y")
    else if x < y
        print("x is less than y")
    else
        print("x is equal to y")
```
### Switch Statement
```wurst
// i is of type int
switch i
    case 1
        print("1")
    case 3
        print("3")
    case 88
        print("88")
    default
        print("not implemented")
```
A `switch` runs the matching case or the `default` branch. Cases do not fall through. Use `|` to combine alternatives. For an enum, cover every member or provide a `default`. You can omit the enum name in case labels.

```wurst
enum Animal
    Sheep
    Dog
    Eagle

function canFly(Animal animal) returns boolean
    switch animal
        case Dog | Sheep
            return false
        case Eagle
            return true
```


### Loops

Both `to` and `downto` include the endpoint if the loop reaches it. For example, `for i = 0 to 4 step 2` visits 0, 2 and 4. Use a positive step with either direction.

```wurst
function countDown(int seconds)
    var remaining = seconds
    while remaining > 0
        print(remaining)
        remaining--

    for i = 0 to 4 step 2
        print(i) // 0, 2, 4

    for i = 3 downto 1
        print(i) // 3, 2, 1
```

`break` leaves the loop. `continue` skips the rest of the current iteration and proceeds to the next one.

```wurst
for u in allUnits
    if not u.isAlive()
        continue
    u.addHP(25.)
```

### For Loops

Use an index loop for an [ArrayList](#choosing-a-collection). Use `for ... in` for collections that provide an `iterator()` method. The two loops below visit the same items in a `LinkedList<int>` named `myList`.


```wurst
for value in myList
    print(value)

let iter = myList.iterator()
while iter.hasNext()
    let value = iter.next()
    print(value)
iter.close()
```

If the iterator provides `close()`, `for ... in` calls it when the loop finishes, including on `break` and before a `return` from the loop body. A hand-written `while` loop needs explicit cleanup on each exit path.

Use `for ... from` when you already have an iterator. This form calls `hasNext()` and `next()` directly. You own the iterator and decide when to close it.

```wurst
let iter = myList.iterator()
for value from iter
    print(value)
iter.close()
```
### Skip

`skip` does nothing. Use it when a block is intentionally empty.

### Iterators

An iterator provides `hasNext() returns boolean` and `next()`, which returns one element and advances the iterator. Add a `close()` method for resources that need releasing. A collection provides `iterator()` to create the iterator for a `for ... in` loop.

#### Group-Iterator
```wurst
function showUnits(group units)
    for u in units
        print(u.getName())

function drainGroup(group units)
    for u from units
        print(u.getName())
```
`for u in units` iterates over a snapshot and leaves the original group intact. `for u from units` uses the group itself as the iterator. Each `next()` removes a unit from the group, leaving the unit in the game. A `break` leaves the unvisited units in the group. In both examples the caller still owns the original group.

#### LinkedList-Iterator

```wurst
import LinkedList

function removeNegative(LinkedList<int> values)
    let iter = values.iterator()
    for value from iter
        if value < 0
            iter.remove()
    iter.close()
```
Use the list iterator’s `remove()` method to remove the current item while traversing the list. Closing the iterator leaves the list available to the caller.

### Assignment Shorthands

These operators update the variable on the left. The comments show the equivalent assignments.

```wurst
i++         // i = i + 1
i--         // i = i - 1
x += y      // x = x + y
x -= y      // x = x - y
x *= y      // x = x * y
x /= y      // x = x / y
```
Because these shorthands simply get translated into their equivalents, they can
be used with overloaded operators, too.

### Packages
A package gives its declarations a namespace. In a project, place `package SomeVSCodePackage` in `wurst/SomeVSCodePackage.wurst`. You can group files into subdirectories without changing their package names.

```wurst
package SomeVSCodePackage
```

### Imports

An `import` makes public declarations from another package available in the importing file.

```wurst
package SomePackage
public constant ANSWER = 42

package Example
import SomePackage

init
    print(ANSWER)
```

Wurst looks for packages in the project’s `wurst/` directory and installed dependencies. Declare project dependencies in `wurst.build` and run `grill install` to populate `_build/dependencies/`.

### import public

An import makes public names available inside the importing package. In this example `B` can use `x`, but `C` gets a compile error because it imports only `B`.

```wurst
package A
public constant x = 5

package B
import A

package C
import B
constant z = x
```

To let `C` use `x`, import `A` directly in `C` or re-export the public names of `A` from `B` with `import public A`.

```wurst
package A
public constant x = 5

package B
import public A

package C
import B
constant z = x
```

### The special Wurst package

The compiler automatically imports the standard library package `Wurst`. It re-exports commonly used packages such as `Printing` and `MagicFunctions`.

Use `import NoWurst` to opt out and import the packages you need explicitly. The standard library uses this to avoid circular dependencies.


### Public declarations
All members of a package are private by default.
If you want to make them visible inside packages that import that package you have to add the keyword "public".

### Constants
A `let` or `constant` binding cannot be reassigned. If it holds a class instance, the instance’s mutable fields can still change. Tuple fields are part of the value itself, so use `var` if you plan to update them.

### Readonly variables

The _readonly_ modifier restricts where a package or member variable may be changed without making the value constant.
A readonly package variable can only be changed from its declaring package. A readonly class or module variable can only be changed by code declared in that class or module, not by subclasses, classes using the module, or other callers.

Combine `public` and `readonly` to let other packages read a value while keeping writes in the declaring package.

```wurst
package Counter

public readonly int count

public function increment()
    count++ // allowed: this function belongs to the declaring package
```

Unlike a _constant_, a readonly variable may be changed repeatedly by its owner. The restriction also applies to compound assignments, increments, and array-element assignments.



### Examples
```wurst
package First
int i // (private by default) Visible inside the package
public int j // public, gets exported

package Second
import First

int k = i // Error
int m = j // Works, because j is public


package Foo
constant int myImportantNumber = 21364 // has to be initialized with declaration

function blub()
    myImportantNumber = 123 // Error

public constant int myPrivateNumber2 = 123 // Correct keyword order
```


### Init blocks
A package can contain several `init` blocks. They run in source order along with the package’s global and static initializers. Declare a global before an `init` block that reads it.

```wurst
package MyPackage
init
    print("this is the initblock")
```

When a package fails to initialize, the generated script can report `Could not initialize package …` and continue with later packages. Check the first failure even if other parts of the map still work.


### Initialization and initlater

An ordinary import initializes the imported package before its importer. A cycle of ordinary imports is an error. When possible, extract the shared code into a third package.

`import initlater` makes names available without requiring the imported package to initialize first. Use it only when your initializer can run without that package’s state.

```wurst
package A
import initlater B
import public initlater C
import D
```
Here only package `D` is guaranteed to be initialized before package `A`.
Packages `B` and `C` are allowed to be initialized later.

### Configuring Packages

A configuration package can override global variables and functions. For a package named `Example`, name its configuration package `Example_config`. Each package can have at most one configuration package.

Mark a declaration with `@configurable` and the matching replacement with `@config`. With both packages present, `x` starts at `42`.

```wurst
package Example
@configurable int x = 5

package Example_config
@config int x = 42
```

For a function, match the signature as well as the name. Here the configured function multiplies its arguments.

```wurst
package Example
@configurable public function math(int x, int y) returns int
    return x + y


package Example_config
@config public function math(int x, int y) returns int
    return x*y
```

## Classes

A class groups data and the methods that operate on it. Use `new` to create an instance, `.` to call a method and `destroy` to release the instance.

```wurst
init
    let counter = new Counter()
    counter.increment()
    print(counter.value) // 1
    destroy counter
```

Wurst objects need explicit cleanup on both Jass and Lua. Assigning an object to another variable copies the reference. Once you destroy the object, every reference to it is stale and its ID can be reused.

The `Counter` class initializes a separate value for each instance.

```wurst
class Counter
    int value = 0

    function increment()
        value++
```

### Constructors

A `construct` block runs whenever you create an instance. The arguments to `new` supply the constructor’s parameters.

```wurst
class Pair
    int a
    int b

    construct(int pA, int pB)
        a = pA
        b = pB

    function add() returns int
        return a + b

init
    let pair = new Pair(2, 4)
    print(pair.add()) // 6
    destroy pair
```

A class can have several constructors with different parameter lists. Use `this(...)` to delegate to another constructor.

```wurst
class Pair
    int a
    int b

    construct(int a, int b)
        this.a = a
        this.b = b

    construct(int both)
        this(both, both)

init
    let pair = new Pair(5)
    print(pair.a + pair.b) // 10
    destroy pair
```

### This

`this` refers to the current instance. Use it to distinguish a field from a parameter with the same name.

```wurst
class Pair
    int a
    int b

    construct(int a, int b)
        this.a = a
        this.b = b
```

### ondestroy

The `ondestroy` block runs when an instance is destroyed. Release resources the instance owns here. For example, the wrapper below takes ownership of the unit passed to its constructor.


```wurst
class UnitWrapper
    unit u

    construct(unit u)
        this.u = u

    ondestroy
        u.remove()
```


### Static Elements

Static fields and functions belong to the class. Access them through the class name without creating an instance.

```wurst
class Scoreboard
    static int array scores

    static function addPoint(int index)
        scores[index]++

init
    Scoreboard.addPoint(0)
    print(Scoreboard.scores[0]) // 1
```

### Compiler-assisted field mapping

The `MagicFunctions` package provides `wurstForFields`, `wurstMapFields` and `wurstNewInstance<T>()`. The compiler expands calls into ordinary field accesses or constructor calls. In these examples `FieldWriter` and `FieldReader` stand for application types with `write` and `read` overloads for `int` and `string`.

```wurst
class PlayerState
    int level = 1
    string name = ""

    function save(FieldWriter writer)
        wurstForFields((fieldName, value) -> writer.write(fieldName, value))

    function load(FieldReader reader)
        wurstMapFields((fieldName, value) -> reader.read(fieldName, value))
```

`wurstForFields` emits one callback invocation for each accessible, non-static instance field. This includes
inherited, module-injected, readonly, and constant fields. The callback must produce a statement.
`wurstMapFields` assigns each callback result back to its field, so every visited field must be mutable. A readonly
or constant field produces a compile-time diagnostic. Static fields are never visited.

The callback receives a field key and the field's current value. The value parameter has a different concrete type
for each generated invocation, despite the `int` placeholder shown by the tooling interface. Leave callback
parameter types inferred and use overloads for the field types your mapper supports. Field iteration itself is
shallow: nested classes, tuples, collections, nullable values, and other composite types require matching library
or user-provided overloads. The compiler does not recursively serialize them.

Both operations also accept an explicit target as their first argument. Class targets are evaluated exactly once.
Class and tuple targets are supported. A tuple passed to `wurstMapFields` must be a variable so the compiler can
write the mapped tuple back once after updating its components.

```wurst
tuple position2d(int x, int y)

function savePosition(position2d position, FieldWriter writer)
    wurstForFields(position, (fieldName, value) -> writer.write(fieldName, value))

function loadPosition(position2d position, FieldReader reader) returns position2d
    var result = position
    wurstMapFields(result, (fieldName, value) -> reader.read(fieldName, value))
    return result
```

Use `wurstNewInstance<T>()` to construct a generic result. Field mapping needs a concrete target type where it appears, so keep `wurstMapFields` in the concrete `PlayerState.load` method above.


```wurst
function createState<T:>() returns T
    return wurstNewInstance<T>()

function loadState(FieldReader reader) returns PlayerState
    let state = createState<PlayerState>()
    state.load(reader)
    return state
```

The helper invokes the normal accessible zero-argument constructor of a concrete, non-abstract class. It does not
allocate an uninitialized object or look up a class by name. Constructor initializers run normally, which lets a
serialization library retain defaults for fields missing from older records.

Field keys come from source names and can include a module qualifier. If saved data must survive renames, map these keys to stable IDs in your serialization code. Your library also defines the file format, versioning and migration rules.

The original unprefixed `forFields`, `mapFields`, and `newInstance<T>()` spellings remain available as compatibility
fallbacks. New code should use the `wurst`-prefixed names to avoid accidental collisions. If an applicable ordinary
function with the same name is visible, normal overload resolution selects that function instead of the compiler
operation.

For portable loaders, use a free function with one construction type parameter. Both targets support calls through a newly constructed receiver, inside generic constructors and `ondestroy`, and through `super`. On Lua, avoid combining independent class and method type parameters for generic construction or dispatching it through a multi-parameter generic interface.

Use `wurstNewInstance<T>()` at runtime. Calling it inside `compiletime(...)` is unsupported. In nested modules, avoid sibling submodules with identically named fields.

See the [Save and Load tutorial](/tutorials/saveload.html) for integration with Warcraft III's file API and the
standard library serialization layers.

Identifiers beginning with `__wurst` are reserved for compiler-generated internals and must not be declared by
user code.

### Array Members

An instance array needs a fixed size. Each `Rectangle` has four points indexed from 0 to 3. Check that callers supply an index in that range.

```wurst
class Rectangle
    vec2 array[4] points

    function getPoint(int index) returns vec2
        return points[index]

    function setPoint(int index, vec2 point)
        points[index] = point
```

### Visibility Rules

By default class elements are visible everywhere. You can add the modifiers _private_ or _protected_ in front of a variable or function definition to restrict its visibility.
Private elements can only be seen from within the class. Protected elements can be seen within the enclosing package and in subclasses.

`readonly` independently controls writes. Other code can read the field below, but only code declared in `Counter` can assign it. This restriction also applies to subclasses.

```wurst
class Counter
    readonly int value

    function setValue(int newValue)
        value = newValue // allowed

init
    let counter = new Counter()
    print(counter.value.toString()) // allowed
    // counter.value = 42 // error outside Counter
    destroy counter
```

### Inheritance
A class can `extend` one superclass. It inherits the accessible members and can be used wherever the superclass is expected. Use `override` to replace an inherited method.

An explicit `super(...)` call must come first in the subclass constructor. If you omit it, the compiler looks for an accessible superclass constructor without arguments.

### Example
```wurst
class Missile
    real damage

    construct(real damage)
        this.damage = damage

    function onCollide(unit u)
        u.addHP(-damage)

class FireballMissile extends Missile
    construct()
        super(50.)

    override function onCollide(unit u)
        super.onCollide(u)
        print("Fireball hit")
```

### Typecasting

`castTo` changes the static type of a value. A class reference can be converted to an integer ID and back to the original type while the object is alive. An integer ID does not keep an object alive.

```wurst
class Counter
    int value = 0

init
    let counter = new Counter()
    let id = counter castTo int
    let sameCounter = id castTo Counter
    sameCounter.value++
    print(counter.value) // 1
    destroy counter
```

You can also narrow a superclass reference when you know its dynamic type.

```wurst
class Shape

class Triangle extends Shape
    function sides() returns int
        return 3

function describe(Shape shape)
    if shape instanceof Triangle
        let tri = shape castTo Triangle
        print(tri.sides())
```

Treat casts as unchecked. Prefer calling a method on a shared interface or superclass when possible.

### Dynamic dispatch

A method call uses the implementation on the actual object, even when the variable holds a superclass reference.

### Example 1
```wurst
class Recipe
    function printOut()
        print("I'm a recipe")

class SwordRecipe extends Recipe
    override function printOut()
        print("I'm a sword recipe")

init
    Recipe recipe = new SwordRecipe()
    recipe.printOut()
    // Prints "I'm a sword recipe"
    destroy recipe
```
### Example 2
```wurst
class A
    string name

    construct(string name)
        this.name = name

    function printName()
        print("Instance of A named: " + name)


class B extends A

    construct(string name)
        super(name)

    override function printName()
        print("Instance of B named: " + name)

init
    A a = new B("first") // This works because B extends A
    a.printName() // prints "Instance of B named: first"
    destroy a
```

The same rule applies when you iterate over a list of superclass references.

### super calls

Use `super` to invoke the superclass implementation from an override. Here `PowerFireBall` doubles the damage before calling the inherited method.

```wurst
class FireBall
    function hitUnit(unit u, real damage)
        u.addHP(-damage)

class PowerFireBall extends FireBall
    override function hitUnit(unit u, real damage)
        super.hitUnit(u, damage * 2)
```

A subclass constructor can pass arguments to its superclass constructor using `super(...)`.

```wurst
class Missile
    vec2 position

    construct(vec2 position)
        this.position = position

class TimedMissile extends Missile
    real duration

    construct(vec2 position, real duration)
        super(position)
        this.duration = duration
```

### instanceof

`o instanceof C` tests whether a live object is an instance of `C` or one of its subtypes. Use it with related reference types. An integer ID alone lacks the type information for this check.

```wurst
class A

class B extends A

init
    A a = new B()

    if a instanceof B
        print("It's a B")
    destroy a
```

### typeId

Use `a.typeId == A.typeId` to test for exactly `A`. A subclass has a different type ID. Avoid saving the numeric value across map builds, since adding classes can change it.

```wurst
// check if a is of class A
if a.typeId == A.typeId
    print("It's an A")
```

A type ID identifies a class. Several live objects of that class can have the same type ID and different instance IDs.

### type partitions

A type partition groups classes and interfaces connected by inheritance or implementation, including indirect connections. On Jass, unrelated partitions can reuse the same integer instance ID. Keep the original type information when storing object references.


### Abstract Classes

An _abstract_ class is a class, that is declared abstract. It may or may not
include abstract functions. You cannot create an instance of an abstract class,
but you can create subclasses for it which are not abstract.

An abstract function is declared with the keyword 'abstract' and by leaving out
an implementation.
```wurst
abstract function onHit()
```

An abstract class can define fields and concrete methods. Here `collide` calls the implementation of `onHit` supplied by each object’s class.

```wurst
abstract class CollidableObject
    abstract function onHit()

    function collide(CollidableObject other)
        onHit()
        other.onHit()

class Ball extends CollidableObject
    override function onHit()
        print("I'm a ball")

class Wall extends CollidableObject
    override function onHit()
        print("I'm a wall")
```

A subclass that leaves any abstract methods unimplemented must itself be abstract.


### Interfaces

```wurst
interface Listener
    function onClick()
    function onAttack(real x, real y) returns boolean

class ExpertListener implements Listener
    override function onClick()
        print("clicked")

    override function onAttack(real x, real y) returns boolean
        return x >= 0 and y >= 0
```

An interface specifies methods that its implementations provide. A concrete class can implement several interfaces and must supply each method that lacks a default implementation.

```wurst
interface Clickable
    function click()

interface Movable
    function moveTo(vec2 pos)

class Marker implements Clickable, Movable
    vec2 position

    override function click()
        print("clicked")

    override function moveTo(vec2 pos)
        position = pos
```

An interface variable can refer to any instance that implements it. This lets you keep different classes in the same list and call their common methods.

### Defender methods

An interface can have functions with an implementation. This implementation is used, when a class implementing the interface
does not provide an implementation of the method itself. Usually this is not needed but in some cases it might
be necessary in order to evolve an interface without breaking its implementing classes.



### Generics

Use **`<T:>` for new generic declarations**. A type parameter lets you implement a container or algorithm once and choose the concrete type at the call site. Write the colon on the declaration, as in `class Box<T:>`. At the call site write `Box<int>` or `Box<string>`.

```wurst
class Box<T:>
    T value

    construct(T value)
        this.value = value
```

Supply a concrete type when you create the box.

```wurst
init
    let box = new Box<int>(42)
    print(box.value)
    destroy box
```

New generics can also store a tuple directly. This example uses `Box` from above.

```wurst
tuple point(int x, int y)

init
    let box = new Box<point>(point(3, 4))
    print(box.value.x) // 3
    destroy box
```

#### Choosing a collection

For appending, indexing and scanning, start with [ArrayList](/stdlib/ref/data/ArrayList/ArrayList.html) if your [installed library](#collections-on-older-patches) provides it. It uses new generics and stores elements directly. Indexing starts at 0. The loop below also works for an empty list because the upper bound is then −1.

```wurst
import ArrayList

init
    let scores = new ArrayList<int>()
    scores.add(10, 20, 30)
    var total = 0
    for i = 0 to scores.size() - 1
        total += scores[i]
    print(total) // 60
    destroy scores
```

* `ArrayList` has no `iterator()`. Use an index loop, or `forEach` with a callback. For removals, `removeAt` preserves order and shifts later elements. `removeAtUnordered` fills the gap with the last element. On Jass, lists of the same element type share a finite backing store. Pass an initial capacity if you know the size.
* Use [LinkedList](/stdlib/ref/data/LinkedList/LinkedList.html) when you need an [iterator that removes the current element](#linkedlist-iterator).
* For integer keys, use [IntMap](/stdlib/ref/data/IntMap/IntMap.html). On `master`, [FastKeyedMap](/stdlib/ref/data/KeyedMap/FastKeyedMap.html) supports handle or string keys with integer or class-reference values. Use it when you don’t need key iteration or a size counter.

Destroy collections you own when finished. If they contain references to objects you also own, arrange to destroy those separately.

#### Collections on older patches

You can use `<T:>` in your own declarations even on older Jass targets. Keep the WurstStdlib2 branch in `wurst.build` matched to your game patch. Switching branches just to get a collection can introduce natives your game lacks.

For projects using `pre1.24` or `pre1.29`, check the installed library revision. If an import fails, look for the package under `_build/dependencies/`. Older revisions can lack one or both collections.

| Task | When available | Fallback for older revisions |
| --- | --- | --- |
| Scan a list | `ArrayList<int>` with an index loop | `LinkedList<int>` with [`for ... in`](#linkedlist-iterator) |
| Look up a value by integer key | `IntMap<int>` | `HashMap<int, int>` |

On Jass, each element type shares `JASS_MAX_ARRAY_SIZE` slots across all its lists. For example, on 1.26a the limit is 8,192 slots. An `IntMap<int>` uses two integer lists, so both count toward the same limit. The [compile-time lookup table](#compiletime-migration) shows both map implementations.

### New Generics (`T:`)

The colon selects native representations for primitives, handles, tuples and class references.

* Jass specializes the code for concrete types, which can increase the generated script size.
* Lua can share code across types. The compiler specializes paths that require a concrete type, such as generic construction or tuple storage.
* Keep all type parameters in a declaration in the same system. A new-style parameter cannot be passed directly to an old-style generic.

#### Generic bounds

A bound states which operations the generic code needs. Define an interface with one type parameter and supply an `implements` block for each concrete type. Call the operation through the type parameter.

```wurst
interface Twice<T:>
    function twice(T value) returns T

implements Twice<int>
    function twice(int value) returns int
        return value * 2

function doubleValue<T: Twice>(T value) returns T
    return T.twice(value)

init
    print(doubleValue(21)) // prints 42
```

Declare the implementation in the package that defines the interface or the concrete type. Only one implementation of each pair is allowed. The built-in `<T: handle>` bound accepts native handle subtypes such as `unit` and `timer` without an `implements` block.

#### Using existing collections

Some library types, including `LinkedList<T>`, `HashMap<K, V>`, `IterableMap<K, V>` and `HashSet<T>`, still use the original generic system. Their declarations determine the representation. Adding a colon at a call site cannot change it.

The original `<T>` system represents values as integers. Integers and class or interface references work directly. For other types the compiler looks for conversions such as `pointToIndex(point value) returns int` and `pointFromIndex(int index) returns point`. The library’s `TypeCasting` package supplies many conversions. Some lose information, for example when scaling and truncating real values.

When moving an API to new generics, check every parameter, return type, callback and nested container that uses the type parameter. A declaration like `function copy<T:>(LinkedList<T> items)` cannot pass its new-style `T` to an old-style list. A concrete `LinkedList<int>` remains valid.

#### Lowering Example (Old Generics)

The following Wurst code demonstrates this representation.

```wurst
class Ref<T>
    T value

    function set(T v)
        value = v

    function get() returns T
        return value

function example(unit someUnit)
    let ru = new Ref<unit>()
    let rs = new Ref<string>()
    ru.set(someUnit)
    rs.set("hello")
    if ru.get() == someUnit
        print(rs.get())
    destroy ru
    destroy rs
```

The generated Jass resembles the following simplified fragment.

```jass
integer array Ref_value

function Ref_set takes integer this, integer v returns nothing
    set Ref_value[this] = v
endfunction

function Ref_get takes integer this returns integer
    return Ref_value[this]
endfunction

// Ref<unit> and Ref<string> share the same erased backing array:
// Ref_value[this]
call Ref_set(ru, unitToIndex(someUnit))
call Ref_set(rs, stringToIndex("hello"))
set u = unitFromIndex(Ref_get(ru))
set s = stringFromIndex(Ref_get(rs))
```

With old generics, different type instantiations commonly share one erased `integer` storage array.

#### Lowering Example (New Generics `T:`)

The following Wurst code demonstrates this representation.

```wurst
class Ref<T:>
    T value

    function set(T v)
        value = v

    function get() returns T
        return value

function example(unit someUnit)
    let ru = new Ref<unit>()
    let rs = new Ref<string>()
    ru.set(someUnit)
    rs.set("hello")
    if ru.get() == someUnit
        print(rs.get())
    destroy ru
    destroy rs
```

The generated Jass resembles the following simplified fragment.

```jass
unit array Ref_unit_value
string array Ref_string_value
integer Ref_unit_nextId = 0
integer Ref_string_nextId = 0

function Ref_unit_create takes nothing returns integer
    set Ref_unit_nextId = Ref_unit_nextId + 1
    return Ref_unit_nextId
endfunction

function Ref_string_create takes nothing returns integer
    set Ref_string_nextId = Ref_string_nextId + 1
    return Ref_string_nextId
endfunction

function Ref_unit_set takes integer this, unit v returns nothing
    set Ref_unit_value[this] = v
endfunction

function Ref_unit_get takes integer this returns unit
    return Ref_unit_value[this]
endfunction

function Ref_string_set takes integer this, string v returns nothing
    set Ref_string_value[this] = v
endfunction

function Ref_string_get takes integer this returns string
    return Ref_string_value[this]
endfunction
```

In this Jass example each concrete instantiation gets its own storage (`Ref_unit_value` and `Ref_string_value`).

<div class="gen-compare-widget">
  <div class="gen-compare-row old">
    <strong>Old generics (<code>T</code>)</strong>
    <span><code>Ref&lt;unit&gt;</code> and <code>Ref&lt;string&gt;</code> share one erased array.</span>
    <code>integer array Ref_value</code>
  </div>
  <div class="gen-compare-row new">
    <strong>New generics (<code>T:</code>)</strong>
    <span>Jass uses specialized arrays and functions.</span>
    <code>unit array Ref_unit_value + string array Ref_string_value</code>
  </div>
</div>

Small accessors may inline to direct array reads. Check the generated script for your target and optimization settings.

### Generic Functions

Write the type parameter after the function name. `forall` returns `true` when every item passes the predicate, including when the list is empty. The caller owns the predicate in this example and destroys it after use.

```wurst
import ArrayList

function forall<T:>(ArrayList<T> items, ArrayListPredicate<T> pred) returns boolean
    for i = 0 to items.size() - 1
        if not pred.isTrueFor(items[i])
            return false
    return true

init
    let items = new ArrayList<int>()
    items.add(2)
    items.add(4)
    ArrayListPredicate<int> even = x -> x mod 2 == 0
    print(forall<int>(items, even))
    destroy even
    destroy items
```

The compiler can infer `T` from the arguments. The call above can also be written as follows.

```wurst
print(forall(items, even))
```

An extension function can delegate to the same implementation. With the declarations above you can call `items.allMatch(even)`.

```wurst
function ArrayList<T>.allMatch<T:>(ArrayListPredicate<T> pred) returns boolean
    return forall(this, pred)
```

### Modules

A `module` groups fields and methods for reuse in classes. `use` brings those members into the class without making it a subtype of the module. You can override methods to customize the behavior.

### Example 1

In this example we just have a class which uses a module A. The resulting program behaves as if the code from module A would be pasted into Class C.

```wurst
module A
    function foo()
        print("foo")

class C
    use A
```

### Example 2

Classes and modules can override functions from the modules they use.

```wurst
// a module to store an integer variable
module IntContainer
    int x

    function getX() returns int
        return x

    function setX(int x)
        this.x = x

// a container which only stores nonnegative ints
module NonNegativeIntContainer
    use IntContainer

    // override the setter to only store nonnegative integers
    override function setX(int x)
        if x >= 0
            IntContainer.setX(x)

class Count
    use NonNegativeIntContainer
```

### Visibility & Usage Rules

* Module members use the same visibility modifiers as class members. Leave off the modifier for a public method. Use `private` for helpers internal to the module.
* A `readonly` module field can only be changed by code declared in that module. A class using it cannot assign it directly.

### Overriding Functions

* Use `override` to replace a method from a module. A qualified call such as `IntContainer.setX(x)` selects the original implementation.
* Resolve conflicting inherited methods with an explicit override when the signatures match.
* Private methods cannot be overridden.

### Abstract Functions

Modules can declare abstract functions: Functions without a given implementation. Abstract functions have to be implemented by the underlying classes.

### Thistype

You can use _thistype_ inside a module to refer to the type of the class which uses the module. This can be useful if you need to cast the class to an integer and back.

## Advanced Concepts

### Enums

An enum gives names to a fixed set of values. Use the enum type in a parameter or field so callers must choose one of those values.

```wurst
enum MyUnitState
    FLYING
    GROUND
    WATER
```

An enum can be the type of an instance field.

```wurst
class Movement
    MyUnitState currentState

    construct(MyUnitState state)
        currentState = state
```

A `switch` on an enum must cover all its members or include a `default` branch.

```wurst
function showState(MyUnitState currentState)
    switch currentState
        case FLYING
            print("flying")
        case GROUND
            print("ground")
        case WATER
            print("water")
```

Where the expected enum type is known, such as a `case` label or `MyUnitState state = GROUND`, you can omit the qualifier. For an inferred binding, write `let state = MyUnitState.GROUND`.

Use `castTo int` to retrieve a member’s numeric value.

```wurst
print((MyUnitState.GROUND castTo int).toString()) // Will print "1"
```

Members are numbered from zero in declaration order. Here `FLYING` is 0, `GROUND` is 1 and `WATER` is 2. Reordering members changes these numbers, so use explicit stable IDs for saved data.


### Tuple Types

A tuple groups several fields into one value. Use it for coordinates or to return several results from a function.

* Assignment and argument passing copy the tuple. A field holding an object reference still points to the same object.
* Tuple values need no `destroy`. Use `var` if you want to update a field.
* New generics such as `Box<T:>` accept tuple values directly. An old-style `Box<T>` needs conversions for the tuple. See [generics](#generics).

```wurst
tuple point(int x, int y)

init
    var original = point(1, 2)
    original.x = 4
    var copy = original
    copy.y = 5
    print(original.y) // 2
    print(copy.y)     // 5

    original = point(original.y, original.x)
    print(original.x) // 2
```

A tuple extension method receives a copy of the value. To update the caller’s variable, return a new tuple and assign it to that variable. See the standard library’s `Vectors` package for examples.

### Extension Functions

An extension function adds method syntax to an existing type. Inside the function, `this` is the receiver. The usual visibility rules apply, so a separate extension cannot read a class’s private fields.

### Declaration
```text
public function ReceiverType.methodName(ParameterType arg) returns ResultType
    // body
```
### Examples
The last function uses the `point` tuple from [tuple types](#tuple-types).

```wurst
function real.half() returns real
    return this / 2

function int.add(int value) returns int
    return this + value

function point.shiftX(int amount) returns point
    return point(this.x + amount, this.y)

init
    var p = point(1, 2)
    p = p.shiftX(3)
    print(p.x) // 4
```

### Vararg Functions

A `vararg` function accepts zero or more arguments of one type. Declare a single `vararg` parameter and iterate over it with `for ... in`.

```wurst
function sum(vararg int values) returns int
    var total = 0
    for value in values
        total += value
    return total

init
    print(sum()) // 0
    print(sum(1, 2, 3)) // 6
```

### Limitations

Wurst specializes a vararg function for each argument count used. On Jass, each generated function can have at most 31 parameters. A method receiver, expanded tuple fields and a stack trace argument can consume some of those slots.


### Interfacing with Jass: `code`, `boolexpr` and filters (a mini Jass 101)

Warcraft III exposes its scripting API in `common.j`. Both Wurst targets support the Jass types `code` and `boolexpr`. You’ll see them in native signatures, especially when working with timers, groups and triggers.

#### The `code` type

A `code` value refers to a function without parameters. The native that receives it determines the callback contract. A timer action returns nothing, while a filter returns a boolean. Use `function` followed by the name to create a reference.

```wurst
function onExpire()
    print("Timer done")
    DestroyTimer(GetExpiredTimer())

init
    let t = CreateTimer()
    TimerStart(t, 1.0, false, function onExpire)
```

A `code` reference cannot capture local variables, take arguments or be stored in an array or instance field. A callback can read context from the engine, for example `GetExpiredTimer()` inside a timer callback or `GetEnumUnit()` inside `ForGroup`.

#### `boolexpr`, `filterfunc` and `conditionfunc`

Many natives that loop over things (groups, forces, events, regions) take a *filter* so they
only act on units you care about. In Jass this filter is a `boolexpr` ("boolean expression").

Pass a function reference to `Filter` or `Condition`. The function must return a `boolean`.

- `Filter(code)` returns a `filterfunc`
- `Condition(code)` returns a `conditionfunc`

Both `filterfunc` and `conditionfunc` are subtypes of `boolexpr`, so either can be passed where
a `boolexpr` is expected. Inside the filter function you read the current unit with
`GetFilterUnit()`.

```wurst
function isAliveFilter() returns boolean
    return GetFilterUnit().isAlive()

function countLiving(vec2 pos) returns int
    let g = CreateGroup()
    let alive = Filter(function isAliveFilter)
    g.enumUnitsInRange(pos, 500., alive)
    let count = g.size()
    DestroyFilter(alive)
    DestroyGroup(g)
    return count
```

If the filter needs an additional value such as a player, a named callback can read it from a global.

```wurst
player enumeratingPlayer

function filterEnemy() returns boolean
    return GetFilterUnit().isEnemyOf(enumeratingPlayer)
```

Set `enumeratingPlayer` before starting the enumeration. A nested enumeration can overwrite that global before the outer enumeration finishes.

<a id="now-that-you-know-this-dont-write-it-this-way"></a>

#### Using a closure instead

`ClosureForGroups` lets you capture the caster directly. Each invocation has its own context, so nested calls need no shared player variable.

```wurst
import ClosureForGroups

function damageEnemies(unit caster, vec2 pos, real radius)
    forUnitsInRange(pos, radius) u ->
        if u.isEnemyOf(caster.getOwner())
            caster.damageTarget(u, 50.)
```

The `forUnitsInRange` helper manages the callback’s lifetime. Other APIs have different ownership rules. See [lambdas and closures](#lambdas-and-closures), [lambdas used as code](#lambda-expressions-as-code-type) and the [Mastering Closures tutorial](/tutorials/getclose.html).

### Lambdas and Closures

A lambda supplies the implementation of a single abstract method. Its expected type can be a functional interface or an abstract class. Here is the full class version of a predicate that recognizes even numbers.

```wurst
interface Predicate<T:>
    function isTrueFor(T value) returns boolean

class IsEven implements Predicate<int>
    override function isTrueFor(int value) returns boolean
        return value mod 2 == 0

init
    let pred = new IsEven()
    print(pred.isTrueFor(3)) // false
    destroy pred
```
You can replace the class and its use with a lambda that implements the same interface.

```wurst
init
    Predicate<int> pred = (int x) -> x mod 2 == 0
    print(pred.isTrueFor(3)) // false
    destroy pred
```

The expression to the right of `->` supplies the method’s result.

```wurst
(int x) -> x mod 2 == 0
```
A closure used as an interface or class instance has an object lifetime. Destroy it when you own it and are finished with it. If an API takes ownership, let that API handle cleanup. Destroying a callback twice can invalidate another object that reused its ID.

### Type inference

The expected type supplies the parameter types. For a single untyped parameter, the parentheses are optional. These lines show three alternatives for the same declaration.

```wurst
Predicate<int> pred = (int x) -> x mod 2 == 0
// Equivalent spellings
// Predicate<int> pred = (x) -> x mod 2 == 0
// Predicate<int> pred = x -> x mod 2 == 0
```

### begin-end expression

Use `begin` and `end` when the body needs multiple statements inside an expression. The `begin` keyword is followed by a newline and an indented block. `doAfter` automatically destroys the callback once it has run.

```wurst
import ClosureTimers

function notifyLater(string message)
    doAfter(10., () -> begin
        print(message)
        print("Done")
    end)
```

A `return` in a lambda exits the callback. Inside an object closure, `it` refers to the closure itself. Some APIs also pass the callback as a parameter. For example, `doPeriodically` passes a `CallbackPeriodic` that you destroy to stop the timer.

```wurst
import ClosureTimers

function watchUnit(unit u)
    doPeriodically(0.5) cb ->
        if not u.isAlive()
            destroy cb
            return
        print(u.getName())
```

### Lambda blocks

When the last argument is a lambda, put it after the closing parenthesis and indent the body after the arrow. This form is equivalent to the `doAfter` example above.


```wurst
import ClosureTimers

function notifyLater(string message)
    doAfter(10.) ->
        print(message)
        print("Done")
```

The callback below receives each unit owned by the player.

```wurst
import ClosureForGroups

function showArmy(player owner)
    forUnitsOfPlayer(owner) u ->
        print(u.getName())
```

### Capturing of Variables

A closure can use local variables from the surrounding function. Here `removeIf` takes ownership of the predicate, tests each item and removes values outside the inclusive interval.

```wurst
import ArrayList

function keepRange(ArrayList<int> values, int low, int high)
    values.removeIf(x -> x < low or x > high)
```
A closure copies the values of captured locals when it is created. Reassigning an outer local later leaves the captured value unchanged. If you capture an object reference, both copies still refer to the same object.

```wurst
interface CallbackFunc
    function run()

init
    var message = "Hello!"
    CallbackFunc callback = () -> print(message)
    message = "Bye!"
    callback.run() // Hello!
    print(message) // Bye!
    destroy callback
```

### Behind the scenes

You can think of the interface closure above as a class with a field for each captured local. Using the same `CallbackFunc` interface, the example behaves like this code.

```wurst
class Greeting implements CallbackFunc
    string message

    construct(string message)
        this.message = message

    override function run()
        print(message)

init
    var message = "Hello!"
    let callback = new Greeting(message)
    message = "Bye!"
    callback.run() // Hello!
    print(message) // Bye!
    destroy callback
```
### Function types

A lambda’s *function type* describes its parameters and return value. The comments show the inferred types.

```wurst
() -> 1
	// type: () -> integer

(real r) -> 2 * r
	// type: (real) -> real

(int x, string s) -> s + I2S(x)
	// type: (int, string) -> string
```

The compiler uses function types internally. To store a lambda in a variable, specify the interface or abstract class it should implement.

```wurst
Predicate<int> pred = (int x) -> x mod 2 == 0
```

With `let` alone the compiler has no target type for this lambda.

```wurst
// Expected error: the lambda needs a target type
let pred = (int x) -> x mod 2 == 0
```
### Lambda expressions as code-type

A parameterless lambda that captures no locals can serve as a `code` callback. This example fails because `x` is a local variable.

```wurst
function startTimer(int x)
    let t = CreateTimer()
    TimerStart(t, 3., false, () -> print(x)) // error: captures x
```

To use a raw callback, attach the value to the timer with `TimerUtils` and release the timer after reading the value.
```wurst
import TimerUtils

function startTimer(int x)
    let t = getTimer()
    t.setData(x)
    t.start(3.) ->
        let expired = GetExpiredTimer()
        let value = expired.getData()
        expired.release()
        print(value)
```
A `code` lambda compiles to a function without an associated Wurst closure object. Resources such as timers still need cleanup.

### Function Overloading

Overloads share a name and differ in the number or types of parameters. The compiler resolves a call using the static types of its arguments. Avoid overlapping parameter types that would make a call ambiguous.

```wurst
function area(real side) returns real
    return side * side

function area(real width, real height) returns real
    return width * height
```

Changing only the return type is insufficient. The following pair of declarations is invalid.

```wurst
function convert(int value) returns real
    return value.toReal()

function convert(int value) returns string
    return value.toString()
```

The following overloads also conflict. A `B` is an `A`, so both signatures would accept a `B` argument.

```wurst
class A
class B extends A

function foo(A value)
    print(value.typeId)

function foo(B value)
    print(value.typeId)
```

Use separate names for these functions or implement the behavior with [dynamic dispatch](#dynamic-dispatch).


### Operator Overloading

Define a method or an extension function with the appropriate operator name. For example, the compiler resolves `a + b` for the tuple below through `op_plus`.

```wurst
tuple offset(int x, int y)

function offset.op_plus(offset other) returns offset
    return offset(this.x + other.x, this.y + other.y)

init
    let result = offset(1, 2) + offset(3, 4)
    print(result.x) // 4
```

The following names cover arithmetic and indexed access.

```text
a + b       a.op_plus(b)
a - b       a.op_minus(b)
a * b       a.op_mult(b)
a / b       a.op_divReal(b)
a[i]        a.op_index(i)
a[i] = v    a.op_indexAssign(i, v)
```

### Annotations

Annotations supply metadata to the compiler and to tools such as the test runner. Declare a custom annotation as a top-level function with `@annotation` and no body. Apply it by prefixing a declaration with `@` and the annotation name.

```wurst
@annotation public function startup()

@startup function welcome()
    print("Hello")
```

The `Annotations` package defines built-in annotations including the following.

```wurst
@annotation public function compiletime()
@annotation public function deprecated()
@annotation public function deprecated(string _message)
@annotation public function compiletimenative()
@annotation public function configurable()
@annotation public function inline()
@annotation public function config()
@annotation public function extern()
```

### Compiletime Execution

The compiler can run Wurst code while building the map. Use `@compiletime` on a function to perform work during the build, `compiletime(expression)` to keep one result in the generated script, and the boolean `compiletime` to tell which phase is running.

### Compiletime Functions

Mark a parameterless top-level or static function with `@compiletime`. The compiler invokes it when it runs the build’s compile-time functions. Use it for side effects such as creating object data. The build ignores the return value.

```wurst
@compiletime function announceBuild()
    print("Building the map")
```

Check `wurst_run.args` if build-time code does not run. The compiler flag `-runcompiletimefunctions` enables compile-time functions and expressions. The separate `-injectobjects` flag writes generated object data into the built map.

A function can also be called at runtime. In this example, the compiler calls `announcePhase` during the build and the `init` block calls it again when the map starts.

```wurst
@compiletime function announcePhase()
    if compiletime
        print("Building the map")
    else
        print("Running the map")

init
    announcePhase()
```

### Compiletime Expressions

`compiletime(...)` comes from `MagicFunctions`. Wurst evaluates its argument once per expression during the build and substitutes the result into the generated script. For example, `blub` below is initialized to `120`.

```wurst
let blub = compiletime(fac(5))

function fac(int x) returns int
    if x <= 1
        return 1
    return x * fac(x - 1)
```

**Each `compiletime(...)` expression produces one value, even inside a loop or a constructor.** The global `SPELL_ID` below reserves one ID for use at runtime. The loop needs a different ID for each ability, so it calls `ABIL_ID_GEN.next()` directly. Wrapping that call in `compiletime(...)` would give all three abilities the same ID.

```wurst
package Main
import Annotations
import ObjectIdGenerator
import AbilityObjEditing

let SPELL_ID = compiletime(ABIL_ID_GEN.next())

@compiletime function createSpells()
    new AbilityDefinitionMountainKingThunderBolt(SPELL_ID)
        ..setName("Wurst Bolt")
    for i = 1 to 3
        let id = ABIL_ID_GEN.next()
        new AbilityDefinitionAttackBonusPlus1(id)
```

The same rule applies to instance fields. When an `@compiletime` function creates several objects, their constructors already run at compile time. Assign `this.id = ABIL_ID_GEN.next()` in the constructor for a fresh ID per instance. Assigning `this.id = compiletime(ABIL_ID_GEN.next())` would share one ID across all instances.

### Compiletime Migration

For a runtime lookup table prepared at compile time, wrap the constructor in `compiletime(...)`. This example uses `IntMap<int>` for integer keys and integer values.
This tells Wurst to keep the map that `buildDamageTable` fills, including its size and entries.
With a plain `new IntMap<int>()`, the game creates a fresh, empty map at startup.

```wurst
package Example
import IntMap

let damageTable = compiletime(new IntMap<int>())

@compiletime function buildDamageTable()
    for i = 1 to 100
        damageTable.put(i, i * i)

function getDamage(int level) returns int
    return damageTable.get(level)

init
    print(damageTable.size()) // 100
    print(getDamage(50))      // 2500
```

If your [installed library](#collections-on-older-patches) lacks `IntMap`, replace `import IntMap` and the declaration of `damageTable` with the following lines. The rest of the example stays the same.

```wurst
import Annotations
import HashMap

let damageTable = compiletime(new HashMap<int, int>())
```

For global scalars and arrays, mark the declaration with `@compiletime` to keep values assigned by a compile-time function.
Wurst copies these assignments into the generated runtime initialization.
Calling `put` changes the map without assigning a new value to `damageTable`, so adding `@compiletime` to the declaration alone would still leave the map empty.

### Execution order

Within a package, Wurst schedules compile-time expressions and functions in source order. A reference can cause an expression to be evaluated earlier, but the result is still reused. Imported packages run first for one-way dependencies. Avoid relying on a particular order inside a cycle.

### Functions available at compiletime

The interpreter implements a subset of the Warcraft III natives for compile-time code and tests. Check the [native providers](https://github.com/wurstscript/WurstScript/tree/master/de.peeeq.wurstscript/src/main/java/de/peeeq/wurstio/jassinterpreter/providers) when a native is unavailable. Test engine-dependent behavior in the game.

### Object Editing Natives

The `ObjEditingNatives` package provides low-level object editing functions. Packages such as `AbilityObjEditing` wrap them with named constructors and setters for built-in objects.

Object IDs are integers. Write a four-character ID with single quotes, as in `'A005'`. Double quotes produce a string. For a series of objects, use a shared [ID generator](#compiletime-expressions) and choose a range that avoids existing custom objects.

This example creates **Wurst Bolt** from the Mountain King’s Storm Bolt. Set the number of levels before applying the presets. The callback receives level numbers starting at 1, so the damage is 400, 500 and 600.

```wurst
package Objects
import Annotations
import AbilityObjEditing

@compiletime function myThunderBolt()
    new AbilityDefinitionMountainKingThunderBolt('A005')
        ..setName("Wurst Bolt")
        ..setLevels(3)
        ..presetDamage(lvl -> 400. + (lvl - 1) * 100.)
        ..presetCooldown(_lvl -> 10.)
        ..presetManaCost(_lvl -> 0)
```

To inspect an existing map’s object data as Wurst source, use the compiler options `-exportobjects path/to/map.w3x -exportobjectsOut path/to/output`. For a combined object data file, add `-exportw3o` to the build. It writes `objectEditingOutput/wurstCreatedObjects.w3o` beside the compiled map.

### Automated Unit Tests

Mark a parameterless function with `@Test`. The `Wurstunit` package supplies the assertion methods and is included by the standard `Wurst` import. The value before `.assertEquals` is the actual result and the argument is the expected result.

```wurst
package DamageTests

function damage(int level) returns int
    return level * level

@Test function firstLevel()
    damage(1).assertEquals(1)

@Test function tenthLevel()
    damage(10).assertEquals(100)
```

Run the tests from your project directory.

```shell
grill test
```

In VS Code, press F1 and search for **Run all unit tests**, **Run unit tests in current file** or **Run unit test under cursor**. To see a failure, change `100` to `99`, run `tenthLevel` and compare the expected and actual values. Restore `100` and rerun the test.

## Coding Conventions
These conventions help keep projects consistent. The compiler also checks some rules, such as the relationship between package and file names.

### Source Code Organization

#### Directory structure

Keep project sources under `wurst/`. Use subfolders to group related packages. Folder names do not form part of a package name.

#### Source file names

Match the file name to its package, including capitalization. For example, `package ClosureEvents` belongs in `ClosureEvents.wurst`. When the file centers on one class, consider giving the package and class the same name.

#### Source file organization

Placing multiple declarations (classes, tuples, top-level functions) in the same Wurst source file is encouraged as long as these declarations are closely related to each other semantically and the file size remains reasonable (not exceeding a few hundred lines).

#### Class layout

Start with fields, then constructors, then methods. Group related methods together and use a consistent order, such as putting high-level operations before their helpers. Keep public functions and their documentation near the top of the package.

Place nested classes next to the code that uses them. Put nested classes used only by external callers at the end.

#### Interface implementation

When implementing an interface, keep the implementing members in the same order as members of the interface (if necessary, interspersed with additional private methods used for the implementation)

#### Overload layout

Always put overloads next to each other in a class.

### Naming Rules

* Use `UpperCamelCase` for packages and classes, as in `MyExamplePackage`.
* Use `lowerCamelCase` for tuples, functions, fields and local variables, as in `currentLevel`.
* Use `UPPER_SNAKE_CASE` for top-level constants, as in `SPELL_ID`.

#### Choosing good names

The name of a class or tuple is usually a noun or a noun phrase explaining what the class is: `ArrayList`, `InstantDummyCaster`.

The name of a function is usually a verb or a verb phrase saying what the method does: `add`, `castImmediate`. The name should also suggest if the method is mutating the object or returning a new one.

The names should make it clear what the purpose of the entity is, so it's best to avoid using meaningless words (Manager, Wrapper etc.) in names.

When using an acronym as part of a declaration name, capitalize it if it consists of two letters (`IOTaskExecutor`). Capitalize only the first letter if it is longer (`LzwCompressor`, `Wc3String`).

### Formatting

In most cases, Wurst follows the Java coding conventions.

Use either 4 spaces or tabs for indentation. But don't mix the two in the same file.

#### Horizontal whitespace

Put spaces around binary operators (`a + b`).

Keep unary operators next to the operand (`-value`, `i++`).

Put a single space after control flow keywords (`if`, `switch`, `for` and `while`). Use parentheses when they clarify a complex expression.

Do not put a space before an opening parenthesis in a method declaration or method call.

```wurst
function showLevel(int level)
    print(level)

init
    showLevel(1)
```

Omit spaces just inside parentheses, brackets and angle brackets. Write `class Pair<K:, V:>` with a space after the comma.

Keep `.`, `..` and `?.` next to the receiver and member name. Start a comment with `//` followed by a space.

As a general rule, avoid horizontal alignment of any kind. Renaming an identifier to a name with a different length should not affect the formatting of either the declaration or any of the usages.

#### Lambda formatting

Put spaces around `->` in an inline lambda. For a multiline callback in the last argument position, use a trailing lambda block.

```wurst
import ArrayList

function showLarge(ArrayList<int> values)
    let large = values.filter(x -> x > 10)
    large.forEach() x ->
        print(x)
    destroy large
```

### Documentation comments

Place a documentation comment directly above the declaration to show it in code completion. Short comments can occupy one line.

`/** This is a short documentation comment. */`

Describe parameters and return values in the comment so readers can understand the contract from the tooltip.

### Avoiding warnings

Address any warnings the compiler shows for your code. If you need to ignore a warning for an intentionally unused variable, prefix it with an underscore `_`.

### Idiomatic use of language features

#### Local variable declaration

Prefer declaring locals at the location where they are needed over declaring them all at the top like in Jass. Merge declarations and first assignments if sensible.

#### Type inference

Prefer using `var` and `let` over explicit types whenever possible.

#### Immutability

Prefer `let` for bindings that stay fixed. Use `var` when reassigning a local or updating part of a tuple.

#### Null-safe access

When a null receiver needs no action, `?.` keeps the check and the call together. The following two forms are equivalent.

```wurst
target?.kill()

// Equivalent explicit check
if target != null
    target.kill()
```

Keep explicit `if x != null` checks when the null case needs its own handling or when the accessed value has a type that cannot represent null.

#### Using loops

A loop is useful when you need an early exit or want to visit items without creating another collection. Use `filter` or `map` when their result expresses the operation clearly. Check who owns the returned collection and any callbacks. In the `showLarge` example, the caller retains `values` and `showLarge` destroys the new list.

### Unit Testing

Write small, descriptive `@Test` functions with at least one assertion. Group tests at the end of the package or in a separate package such as `DamageTests`. See [automated unit tests](#automated-unit-tests) for the commands.
