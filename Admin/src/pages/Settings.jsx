import { useState } from 'react'
import { Save, Bell, Lock, User, Globe } from 'lucide-react'
import * as Tabs from '@radix-ui/react-tabs'
import toast from 'react-hot-toast'

const SETTINGS_KEY = 'gugugaga_admin_settings'
const DEFAULT_SETTINGS = {
  siteName: 'GuGuGaGa Admin',
  siteEmail: 'admin@example.com',
  notifications: {
    email: true,
    push: false,
    sms: false,
  },
  language: 'vi',
  timezone: 'Asia/Ho_Chi_Minh',
}

function loadSettings() {
  try {
    const raw = localStorage.getItem(SETTINGS_KEY)
    if (!raw) return DEFAULT_SETTINGS
    return { ...DEFAULT_SETTINGS, ...JSON.parse(raw) }
  } catch {
    return DEFAULT_SETTINGS
  }
}

export default function Settings() {
  const [settings, setSettings] = useState(loadSettings)

  const handleSave = () => {
    try {
      localStorage.setItem(SETTINGS_KEY, JSON.stringify(settings))
      toast.success('Đã lưu cài đặt trên trình duyệt này!')
    } catch {
      toast.error('Không thể lưu cài đặt.')
    }
  }

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-3xl font-bold text-gray-900">Cài đặt</h1>
        <p className="text-gray-600 mt-1">
          Tùy chọn giao diện quản trị (được lưu cục bộ trên trình duyệt này)
        </p>
      </div>

      <div className="bg-white rounded-lg shadow-sm border border-gray-200">
        <Tabs.Root defaultValue="general" className="w-full">
          <Tabs.List className="flex border-b border-gray-200">
            <Tabs.Trigger
              value="general"
              className="px-6 py-3 text-sm font-medium text-gray-600 hover:text-gray-900 border-b-2 border-transparent data-[state=active]:border-orange-700 data-[state=active]:text-orange-700 transition-colors cursor-pointer"
            >
              <div className="flex items-center gap-2">
                <Globe size={18} />
                <span>Tổng quan</span>
              </div>
            </Tabs.Trigger>
            <Tabs.Trigger
              value="notifications"
              className="px-6 py-3 text-sm font-medium text-gray-600 hover:text-gray-900 border-b-2 border-transparent data-[state=active]:border-orange-700 data-[state=active]:text-orange-700 transition-colors cursor-pointer"
            >
              <div className="flex items-center gap-2">
                <Bell size={18} />
                <span>Thông báo</span>
              </div>
            </Tabs.Trigger>
            <Tabs.Trigger
              value="security"
              className="px-6 py-3 text-sm font-medium text-gray-600 hover:text-gray-900 border-b-2 border-transparent data-[state=active]:border-orange-700 data-[state=active]:text-orange-700 transition-colors cursor-pointer"
            >
              <div className="flex items-center gap-2">
                <Lock size={18} />
                <span>Bảo mật</span>
              </div>
            </Tabs.Trigger>
            <Tabs.Trigger
              value="profile"
              className="px-6 py-3 text-sm font-medium text-gray-600 hover:text-gray-900 border-b-2 border-transparent data-[state=active]:border-orange-700 data-[state=active]:text-orange-700 transition-colors cursor-pointer"
            >
              <div className="flex items-center gap-2">
                <User size={18} />
                <span>Hồ sơ</span>
              </div>
            </Tabs.Trigger>
          </Tabs.List>

          <div className="p-6">
            <Tabs.Content value="general" className="space-y-6">
              <div>
                <h2 className="text-lg font-semibold text-gray-900 mb-4">Cài đặt chung</h2>
                <div className="space-y-4">
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Tên trang web
                    </label>
                    <input
                      type="text"
                      value={settings.siteName}
                      onChange={(e) => setSettings({ ...settings, siteName: e.target.value })}
                      className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Email hệ thống
                    </label>
                    <input
                      type="email"
                      value={settings.siteEmail}
                      onChange={(e) => setSettings({ ...settings, siteEmail: e.target.value })}
                      className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Múi giờ
                    </label>
                    <select
                      value={settings.timezone}
                      onChange={(e) => setSettings({ ...settings, timezone: e.target.value })}
                      className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                    >
                      <option value="Asia/Ho_Chi_Minh">Asia/Ho_Chi_Minh</option>
                      <option value="UTC">UTC</option>
                    </select>
                  </div>
                </div>
              </div>
            </Tabs.Content>

            <Tabs.Content value="notifications" className="space-y-6">
              <div>
                <h2 className="text-lg font-semibold text-gray-900 mb-4">Cài đặt thông báo</h2>
                <div className="space-y-4">
                  <label className="flex items-center justify-between p-4 border border-gray-200 rounded-lg cursor-pointer hover:bg-gray-50">
                    <div>
                      <p className="font-medium text-gray-900">Thông báo qua Email</p>
                      <p className="text-sm text-gray-500">Nhận thông báo qua email</p>
                    </div>
                    <input
                      type="checkbox"
                      checked={settings.notifications.email}
                      onChange={(e) =>
                        setSettings({
                          ...settings,
                          notifications: { ...settings.notifications, email: e.target.checked },
                        })
                      }
                      className="w-5 h-5 accent-orange-700 rounded focus:ring-orange-500 cursor-pointer"
                    />
                  </label>
                  <label className="flex items-center justify-between p-4 border border-gray-200 rounded-lg cursor-pointer hover:bg-gray-50">
                    <div>
                      <p className="font-medium text-gray-900">Thông báo đẩy</p>
                      <p className="text-sm text-gray-500">Nhận thông báo đẩy trên trình duyệt</p>
                    </div>
                    <input
                      type="checkbox"
                      checked={settings.notifications.push}
                      onChange={(e) =>
                        setSettings({
                          ...settings,
                          notifications: { ...settings.notifications, push: e.target.checked },
                        })
                      }
                      className="w-5 h-5 accent-orange-700 rounded focus:ring-orange-500 cursor-pointer"
                    />
                  </label>
                  <label className="flex items-center justify-between p-4 border border-gray-200 rounded-lg cursor-pointer hover:bg-gray-50">
                    <div>
                      <p className="font-medium text-gray-900">Thông báo SMS</p>
                      <p className="text-sm text-gray-500">Nhận thông báo qua tin nhắn</p>
                    </div>
                    <input
                      type="checkbox"
                      checked={settings.notifications.sms}
                      onChange={(e) =>
                        setSettings({
                          ...settings,
                          notifications: { ...settings.notifications, sms: e.target.checked },
                        })
                      }
                      className="w-5 h-5 accent-orange-700 rounded focus:ring-orange-500 cursor-pointer"
                    />
                  </label>
                </div>
              </div>
            </Tabs.Content>

            <Tabs.Content value="security" className="space-y-6">
              <div>
                <h2 className="text-lg font-semibold text-gray-900 mb-2">Bảo mật</h2>
                <p className="text-sm text-amber-800 bg-amber-50 border border-amber-200 rounded-lg p-3">
                  Đổi mật khẩu Admin trực tiếp trên giao diện chưa kết nối backend trong bản demo. Vui lòng cập nhật qua script seed hoặc quản trị viên hệ thống.
                </p>
              </div>
            </Tabs.Content>

            <Tabs.Content value="profile" className="space-y-6">
              <div>
                <h2 className="text-lg font-semibold text-gray-900 mb-4">Thông tin cá nhân</h2>
                <div className="space-y-4">
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Họ và tên
                    </label>
                    <input
                      type="text"
                      defaultValue="Admin User"
                      className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Email
                    </label>
                    <input
                      type="email"
                      defaultValue="admin@example.com"
                      className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-2">
                      Số điện thoại
                    </label>
                    <input
                      type="tel"
                      defaultValue="+84 123 456 789"
                      className="w-full px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                    />
                  </div>
                </div>
              </div>
            </Tabs.Content>
          </div>
        </Tabs.Root>

        <div className="px-6 py-4 border-t border-gray-200 flex justify-end">
          <button
            onClick={handleSave}
            className="flex items-center gap-2 px-5 py-2.5 bg-orange-700 text-white rounded-xl font-bold hover:bg-orange-800 transition-colors cursor-pointer shadow-sm"
          >
            <Save size={18} />
            <span>Lưu thay đổi</span>
          </button>
        </div>
      </div>
    </div>
  )
}

