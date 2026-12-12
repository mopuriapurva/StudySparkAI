const BasePage = require('./BasePage');

class AppPage extends BasePage {
  async switchToRegister() {
    await this.clickSemantic('auth_toggle_mode_btn', 'Create Account');
    await this.findSemantic('register_full_name_field', 'Full Name');
  }

  async switchToLogin() {
    await this.clickSemantic('auth_toggle_mode_btn', 'Back to Sign In');
  }

  async switchToForgotPassword() {
    await this.clickSemantic('auth_forgot_password_link', 'Forgot Password');
  }

  async login(email, password) {
    await this.typeSemantic('auth_email_field', 'Email Address', email);
    await this.typeSemantic('auth_password_field', 'Password', password);
    await this.clickSemantic('auth_submit_btn', 'Sign In');
  }

  async register({ fullName, email, password, confirmPassword, university = '', major = '' }) {
    await this.typeSemantic('register_full_name_field', 'Full Name', fullName);
    await this.typeSemantic('auth_email_field', 'Email Address', email);
    await this.typeSemantic('auth_password_field', 'Password', password);
    await this.typeSemantic('register_confirm_password_field', 'Confirm Password', confirmPassword ?? password);
    if (university) await this.typeSemantic('register_university_field', 'University', university);
    if (major) await this.typeSemantic('register_major_field', 'Major', major);
    await this.clickSemantic('auth_submit_btn', 'Create Account');
  }

  async navigateTo(navId, label) {
    await this.clickSemantic(navId, label);
    await this.sleep(350);
  }
}

module.exports = AppPage;
