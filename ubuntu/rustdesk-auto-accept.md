# Automatically Accept RustDesk Connections

On the **computer being controlled**:

1. Open **RustDesk → Settings → Security** and unlock the settings if prompted.
2. Under **Password**, set a strong **permanent password**.
3. Change the approval mode to **Accept via password**.
4. Optionally select **Use permanent password** to disable authentication with the changing one-time password.

On the controlling computer, connect using the remote device's **ID and permanent password**. The session will be accepted automatically without clicking **Accept**. Save the password in RustDesk or its address book to avoid entering it each time.

If approval is still requested, confirm that the controlling client is supplying the saved password and that no additional 2FA is required.

> **Security:** Anyone who obtains the device ID and permanent password may be able to access the computer. Use a unique password and restrict RustDesk permissions appropriately.

[Official RustDesk documentation](https://rustdesk.com/docs/en/self-host/client-configuration/advanced-settings/#approve-mode)
