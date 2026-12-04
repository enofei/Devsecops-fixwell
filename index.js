// Simple JavaScript greet function
function greet(name) {
    return `Hello, ${name}!`;
}

// Execute when imported or run directly
if (require) {
    module.exports.greet = greet;
}
