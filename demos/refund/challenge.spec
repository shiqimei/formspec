spec RefundChallenge {
    case repeat_defect {
        given Request { age: 86400, opened: true, finalSale: true, verifiedDefect: true, alreadyRefunded: true }
        expect opposed
    }
    case final_sale_defect {
        given Request { age: 2592000, opened: true, finalSale: true, verifiedDefect: true, alreadyRefunded: false }
        expect supported
    }
    case expired_defect {
        given Request { age: 2592001, opened: true, finalSale: true, verifiedDefect: true, alreadyRefunded: false }
        expect opposed
    }
}
