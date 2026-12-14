const FormValidator = (() => {
    const EMAIL_REGEX = /^(?!.*@(.)\1{2,}\.)[A-Za-z0-9+_.-]{2,}@[A-Za-z0-9.-]{2,}\.[A-Za-z]{2,}$/;
    const VN_PHONE_REGEX = /^(0|\+84)(3|5|7|8|9)[0-9]{8}$|^0[2][0-9]{8,9}$/;

    function errorHost(input) {
        if (!input || !input.parentElement) return null;
        const step = input.closest('.fe-step, .input-group, .mp-qty');
        if (step && step.parentElement) return step.parentElement;
        return input.parentElement;
    }

    function showError(input, message) {
        input.classList.add('is-invalid');
        const host = errorHost(input);
        let errNode = host ? host.querySelector('.form-error') : null;
        if (!errNode && host) {
            errNode = document.createElement('span');
            errNode.className = 'form-error';
            errNode.style.display = 'block';
            host.appendChild(errNode);
        }
        if (errNode) errNode.textContent = message;
    }

    function clearError(input) {
        input.classList.remove('is-invalid');
        const host = errorHost(input);
        const errNode = host ? host.querySelector('.form-error') : null;
        if (errNode) errNode.textContent = '';
    }

    function validateField(input) {
        const rulesRaw = input.getAttribute('data-rules');
        if (!rulesRaw) return true;
        const value = (input.value || '').trim();
        for (const rule of rulesRaw.split('|')) {
            if (rule === 'required' && !value) {
                showError(input, input.getAttribute('data-msg-required') || 'Trường này không được để trống.');
                return false;
            }
            if (!value) continue;
            if (rule === 'email' && !EMAIL_REGEX.test(value)) { showError(input, 'Địa chỉ email không đúng định dạng.'); return false; }
            if (rule === 'phone' && !VN_PHONE_REGEX.test(value.replace(/\s+/g, ''))) { showError(input, 'Số điện thoại Việt Nam không hợp lệ (VD: 0901234567).'); return false; }
            if (rule.startsWith('min:')) {
                const minLen = parseInt(rule.split(':')[1], 10);
                if (value.length < minLen) { showError(input, `Vui lòng nhập tối thiểu ${minLen} ký tự.`); return false; }
            }
            if (rule.startsWith('match:')) {
                const target = document.querySelector(rule.split(':')[1]);
                if (target && target.value.trim() !== value) { showError(input, 'Giá trị xác nhận không khớp.'); return false; }
            }
            if (rule === 'positive' && (isNaN(Number(value)) || Number(value) <= 0)) { showError(input, 'Giá trị phải là số lớn hơn 0.'); return false; }
            if (rule === 'nonNegative' && (isNaN(Number(value)) || Number(value) < 0)) { showError(input, 'Giá trị không được âm.'); return false; }
        }
        clearError(input);
        return true;
    }

    function attach(form) {
        const fields = form.querySelectorAll('[data-rules]');
        fields.forEach(input => {
            input.addEventListener('blur', () => validateField(input));
            input.addEventListener('input', () => { if (input.classList.contains('is-invalid')) validateField(input); });
        });
        form.addEventListener('submit', e => {
            let valid = true;
            let firstInvalid = null;
            fields.forEach(input => { if (!validateField(input)) { valid = false; if (!firstInvalid) firstInvalid = input; } });
            if (!valid) {
                e.preventDefault();
                if (firstInvalid) firstInvalid.focus();
                if (typeof App !== 'undefined') App.toast('Vui lòng kiểm tra lại các trường thông tin chưa hợp lệ.', 'warning');
            }
        });
    }

    document.addEventListener('DOMContentLoaded', () => {
        document.querySelectorAll('form[data-validate="true"]').forEach(attach);
    });
    return { validateField, attach, showError, clearError };
})();
