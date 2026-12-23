class_name TestCase
extends Node
## Base class for tests. Every method named test_* is run on a fresh instance.
##
## The instance is inside the scene tree while its test runs, so tests can add
## child nodes (freed automatically) and may use await.

var assertion_count: int = 0
var failures: PackedStringArray = []


## Runs before each test. Override when needed.
func before_each() -> void:
	pass


## Runs after each test. Override when needed.
func after_each() -> void:
	pass


func assert_true(condition: bool, message: String = "expected true") -> void:
	assertion_count += 1
	if not condition:
		failures.append(message)


func assert_false(condition: bool, message: String = "expected false") -> void:
	assert_true(not condition, message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	var matches: bool = typeof(actual) == typeof(expected) and actual == expected
	var details: String = "expected <%s>, got <%s>" % [str(expected), str(actual)]
	assert_true(matches, details if message.is_empty() else "%s: %s" % [message, details])
