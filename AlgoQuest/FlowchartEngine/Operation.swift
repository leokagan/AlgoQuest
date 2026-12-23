import Foundation

/// A block with its fields checked and its expressions parsed, ready to run.
enum Operation: Sendable {
    case start
    case end
    case declare(String, DataType)
    case assign(String, ParsedExpression)
    case branch(ParsedExpression)
    case whileLoop(ParsedExpression)
    case forLoop(counter: String, start: ParsedExpression, end: ParsedExpression, step: ParsedExpression)
    case read(String)
    case write(ParsedExpression)

    init(_ block: FlowchartBlock) throws(ExecutionError) {
        func fail(_ reason: ExecutionError.Reason) -> ExecutionError {
            ExecutionError(blockID: block.id, reason: reason)
        }
        func name(_ text: String?) throws(ExecutionError) -> String {
            guard let text, !text.isEmpty else { throw fail(.incompleteBlock) }
            guard Tokenizer.isValidVariableName(text) else { throw fail(.invalidVariableName(text)) }
            return text
        }
        func parse(_ source: String?) throws(ExecutionError) -> ParsedExpression {
            guard let source else { throw fail(.incompleteBlock) }
            do {
                return try ParsedExpression(source)
            } catch let error as ExpressionError {
                throw fail(.expression(error))
            } catch {
                throw fail(.incompleteBlock)
            }
        }

        switch block.type {
        case .start:
            self = .start
        case .end:
            self = .end
        case .declare:
            guard let type = block.dataType else { throw fail(.incompleteBlock) }
            self = .declare(try name(block.variableName), type)
        case .assignment:
            self = .assign(try name(block.variableName), try parse(block.expression))
        case .ifBlock:
            self = .branch(try parse(block.condition))
        case .whileLoop:
            self = .whileLoop(try parse(block.condition))
        case .forLoop:
            guard let loop = block.forLoop else { throw fail(.incompleteBlock) }
            self = .forLoop(
                counter: try name(loop.counter),
                start: try parse(loop.start), end: try parse(loop.end), step: try parse(loop.step)
            )
        case .read:
            self = .read(try name(block.variableName))
        case .write:
            self = .write(try parse(block.expression))
        }
    }
}
