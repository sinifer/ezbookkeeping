let verifiedRegisterPassword: string = '';

export function setVerifiedRegisterPassword(password: string): void {
    verifiedRegisterPassword = password;
}

export function getVerifiedRegisterPassword(): string {
    return verifiedRegisterPassword;
}

export function clearVerifiedRegisterPassword(): void {
    verifiedRegisterPassword = '';
}
