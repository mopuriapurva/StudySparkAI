const BasePage = require('./BasePage');

class AuthPage extends BasePage {
  async switchToRegister() {
    await this.clickSemantic('auth_toggle_mode_btn', 'Create Account');
    await this.findByIdentifierOrLabel('register_full_name_field', 'Full Name');
  }

  async switchToLogin() {
    await this.clickSemantic('auth_toggle_mode_btn', 'Back to Sign In');
  }

  async switchToForgotPassword() {
    await this.clickSemantic('auth_forgot_password_link', 'Forgot Password');
  }

  async register({ fullName, email, password, confirmPassword, university = '', major = '' }) {
    await this.typeIntoSemantic('register_full_name_field', 'Full Name', fullName);
    await this.typeIntoSemantic('auth_email_field', 'Email Address', email);
    await this.typeIntoSemantic('auth_password_field', 'Password', password);
    await this.typeIntoSemantic('register_confirm_password_field', 'Confirm Password', confirmPassword ?? password);
    if (university) {
      await this.typeIntoSemantic('register_university_field', 'University', university);
    }
    if (major) {
      await this.typeIntoSemantic('register_major_field', 'Major', major);
    }
    await this.clickSemantic('auth_submit_btn', 'Create Account');
  }

  async login(email, password) {
    await this.typeIntoSemantic('auth_email_field', 'Email Address', email);
    await this.typeIntoSemantic('auth_password_field', 'Password', password);
    await this.clickSemantic('auth_submit_btn', 'Sign In');
  }
}

module.exports = AuthPage;
