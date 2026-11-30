package com.romanticdining.service;

/**
 * Domain-level exception thrown by Service classes when business rules or input validations fail.
 * Caught cleanly by Servlets to render user-friendly Vietnamese messages (never stack traces).
 */
public class BusinessException extends RuntimeException {

    private static final long serialVersionUID = 1L;

    public BusinessException(String message) {
        super(message);
    }

    public BusinessException(String message, Throwable cause) {
        super(message, cause);
    }
}
