import { useState } from "react";
import {
  Search,
  Filter,
  MoreVertical,
  Eye,
  Package,
  X,
  Truck,
  CheckCircle2,
  Clock,
  Ban,
  RefreshCw,
} from "lucide-react";
import * as DropdownMenu from "@radix-ui/react-dropdown-menu";
import * as Dialog from "@radix-ui/react-dialog";
import Pagination from "../components/Pagination";
import useOrders from "../hooks/useOrders";
import { driverService } from "../services/driverService";

// Nhãn thanh toán: đơn online phải "Đã thanh toán" mới xác nhận được; COD thu tiền khi giao
function PaymentBadge({ order }) {
  const paid = order.paymentStatus === "PAID";
  const cod = order.paymentMethod === "COD";
  const [text, cls] = paid
    ? ["Đã thanh toán", "bg-emerald-50 text-emerald-700 border border-emerald-200 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-800"]
    : cod
    ? ["Thu khi giao", "bg-amber-50 text-amber-800 border border-amber-200 dark:bg-amber-950/40 dark:text-amber-300 dark:border-amber-800"]
    : ["Chưa thanh toán", "bg-red-50 text-red-700 border border-red-200 dark:bg-red-950/40 dark:text-red-300 dark:border-red-800"];
  return (
    <span className={`inline-block mt-1 px-2 py-0.5 text-xs font-semibold rounded-full ${cls}`}>
      {text}
    </span>
  );
}

// Các trạng thái được chuyển tới từ trạng thái hiện tại (khớp Backend/src/utils/orderflow.js)
const NEXT_STATUSES = {
  PENDING: ["ACCEPTED", "CANCELLED"],
  ACCEPTED: ["CANCELLED"], // "Đang giao" chỉ qua nút giao tài xế
  DRIVER_ASSIGNED: ["DELIVERED", "CANCELLED"],
  DELIVERED: [],
  CANCELLED: [],
};

const isOnlineUnpaid = (order) =>
  ["BANKING", "MOMO"].includes(String(order.paymentMethod || "").toUpperCase()) &&
  order.paymentStatus !== "PAID";

export default function Orders() {
  const { orders, loading, fetchOrders, updateOrderStatus, assignDriver } = useOrders();
  const [searchTerm, setSearchTerm] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [detailDialogOpen, setDetailDialogOpen] = useState(false);
  const [statusDialogOpen, setStatusDialogOpen] = useState(false);
  const [assignDialogOpen, setAssignDialogOpen] = useState(false);
  const [drivers, setDrivers] = useState([]);
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [confirmingId, setConfirmingId] = useState(null);
  const [currentPage, setCurrentPage] = useState(1);
  const itemsPerPage = 10;

  const statusCounts = {
    all: orders.length,
    PENDING: orders.filter((o) => o.status === "PENDING").length,
    ACCEPTED: orders.filter((o) => o.status === "ACCEPTED").length,
    DRIVER_ASSIGNED: orders.filter((o) => o.status === "DRIVER_ASSIGNED").length,
    DELIVERED: orders.filter((o) => o.status === "DELIVERED").length,
    CANCELLED: orders.filter((o) => o.status === "CANCELLED").length,
  };

  const filteredOrders = orders.filter((order) => {
    const matchesSearch =
      (order._id || order.id).toString().toLowerCase().includes(searchTerm.toLowerCase()) ||
      (order.deliveryPhone && order.deliveryPhone.includes(searchTerm)) ||
      (order.deliveryAddress &&
        order.deliveryAddress.toLowerCase().includes(searchTerm.toLowerCase()));
    const matchesStatus =
      statusFilter === "all" || order.status === statusFilter;
    return matchesSearch && matchesStatus;
  });

  const totalPages = Math.ceil(filteredOrders.length / itemsPerPage);
  const validPage = currentPage > totalPages && totalPages > 0 ? 1 : currentPage;
  const startIndex = (validPage - 1) * itemsPerPage;
  const paginatedOrders = filteredOrders.slice(startIndex, startIndex + itemsPerPage);

  const getStatusColor = (status) => {
    switch (status) {
      case "PENDING":
        return "bg-amber-100 text-amber-800 border border-amber-200 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-800";
      case "ACCEPTED":
        return "bg-blue-100 text-blue-800 border border-blue-200 dark:bg-blue-950/50 dark:text-blue-300 dark:border-blue-800";
      case "DRIVER_ASSIGNED":
        return "bg-purple-100 text-purple-800 border border-purple-200 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-800";
      case "DELIVERED":
        return "bg-emerald-100 text-emerald-800 border border-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800";
      case "CANCELLED":
        return "bg-red-100 text-red-800 border border-red-200 dark:bg-red-950/50 dark:text-red-300 dark:border-red-800";
      default:
        return "bg-gray-100 text-gray-700";
    }
  };

  const getStatusText = (status) => {
    switch (status) {
      case "PENDING":
        return "Chờ xác nhận";
      case "ACCEPTED":
        return "Đã xác nhận";
      case "DRIVER_ASSIGNED":
        return "Đang giao";
      case "DELIVERED":
        return "Đã giao";
      case "CANCELLED":
        return "Đã hủy";
      default:
        return status;
    }
  };

  const getPaymentMethodText = (method) => {
    switch (method) {
      case "COD":
        return "Tiền mặt (COD)";
      case "MOMO":
        return "Thanh toán online";
      case "BANKING":
        return "Chuyển khoản QR";
      default:
        return method;
    }
  };

  const formatPrice = (price) =>
    new Intl.NumberFormat("vi-VN", {
      style: "currency",
      currency: "VND",
    }).format(price || 0);

  const formatDate = (isoString) => {
    if (!isoString) return "";
    const date = new Date(isoString);
    if (isNaN(date.getTime())) return isoString;
    return date.toLocaleString("vi-VN", {
      day: "2-digit",
      month: "2-digit",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  };

  const handleQuickConfirm = async (order) => {
    const id = order._id || order.id;
    setConfirmingId(id);
    try {
      await updateOrderStatus(id, "ACCEPTED");
    } finally {
      setConfirmingId(null);
    }
  };

  const handleViewDetail = (order) => {
    setSelectedOrder(order);
    setDetailDialogOpen(true);
  };

  const handleUpdateStatus = (order) => {
    setSelectedOrder(order);
    setStatusDialogOpen(true);
  };

  const confirmStatusUpdate = async (newStatus) => {
    if (selectedOrder) {
      const success = await updateOrderStatus(
        selectedOrder._id || selectedOrder.id,
        newStatus
      );
      if (success) {
        setStatusDialogOpen(false);
        setSelectedOrder(null);
      }
    }
  };

  const handleAssignDriver = async (order) => {
    setSelectedOrder(order);
    try {
      const data = await driverService.getAll();
      setDrivers(data.data || data);
      setAssignDialogOpen(true);
    } catch (error) {
      console.error(error);
    }
  };

  const confirmAssign = async (driverId) => {
    if (selectedOrder && driverId) {
      const success = await assignDriver(
        selectedOrder._id || selectedOrder.id,
        driverId
      );
      if (success) {
        setAssignDialogOpen(false);
        setSelectedOrder(null);
      }
    }
  };

  const statusTabs = [
    { key: "all", label: "Tất cả", icon: Package },
    { key: "PENDING", label: "Chờ xác nhận", icon: Clock, highlight: true },
    { key: "ACCEPTED", label: "Đã xác nhận", icon: CheckCircle2 },
    { key: "DRIVER_ASSIGNED", label: "Đang giao", icon: Truck },
    { key: "DELIVERED", label: "Đã giao", icon: CheckCircle2 },
    { key: "CANCELLED", label: "Đã hủy", icon: Ban },
  ];

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-end sm:justify-between gap-2">
        <div>
          <h1 className="text-2xl lg:text-3xl font-extrabold text-gray-900 tracking-tight">
            Quản lý đơn hàng
          </h1>
          <p className="text-gray-600 mt-1 text-sm">
            Bấm <strong>Xác nhận</strong> để chuyển đơn sang cho tài xế nhận giao ngay.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2 self-start">
          <button
            type="button"
            onClick={() => fetchOrders(false)}
            disabled={loading}
            className="inline-flex items-center gap-1.5 px-3 py-2 rounded-xl bg-white text-gray-700 border border-gray-200 text-xs font-semibold hover:bg-gray-50 transition-colors cursor-pointer"
            title="Tự động làm mới mỗi 10 giây"
          >
            <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
            <RefreshCw size={14} className={loading ? "animate-spin" : ""} />
            <span>Tự cập nhật 10s</span>
          </button>
          {statusCounts.PENDING > 0 && (
            <button
              type="button"
              onClick={() => {
                setStatusFilter("PENDING");
                setCurrentPage(1);
              }}
              className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-amber-100 text-amber-800 border border-amber-300 text-sm font-semibold hover:bg-amber-200 transition-colors cursor-pointer"
            >
              <Clock size={16} />
              <span>{statusCounts.PENDING} đơn đang chờ xác nhận</span>
            </button>
          )}
        </div>
      </div>

      {/* Quick Status Filter Pills */}
      <div className="flex flex-wrap gap-2">
        {statusTabs.map((tab) => {
          const Icon = tab.icon;
          const active = statusFilter === tab.key;
          return (
            <button
              key={tab.key}
              type="button"
              onClick={() => {
                setStatusFilter(tab.key);
                setCurrentPage(1);
              }}
              className={`inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-sm font-semibold transition-all cursor-pointer border ${
                active
                  ? "bg-orange-700 text-white border-orange-700 shadow-sm"
                  : "bg-white text-gray-700 border-gray-200 hover:bg-gray-50"
              }`}
            >
              <Icon size={15} />
              <span>{tab.label}</span>
              <span
                className={`ml-1 px-1.5 py-0.5 text-xs rounded-full ${
                  active
                    ? "bg-white/20 text-white"
                    : tab.highlight && statusCounts[tab.key] > 0
                    ? "bg-amber-100 text-amber-800"
                    : "bg-gray-100 text-gray-600"
                }`}
              >
                {statusCounts[tab.key]}
              </span>
            </button>
          );
        })}
      </div>

      {/* Search & Select Filters */}
      <div className="bg-white rounded-2xl shadow-sm border border-gray-200 p-4">
        <div className="flex flex-col md:flex-row gap-3">
          <div className="relative flex-1">
            <Search
              className="absolute left-3.5 top-1/2 -translate-y-1/2 text-gray-400"
              size={18}
            />
            <input
              type="text"
              placeholder="Tìm theo mã đơn, số điện thoại hoặc địa chỉ..."
              value={searchTerm}
              onChange={(e) => {
                setSearchTerm(e.target.value);
                setCurrentPage(1);
              }}
              className="w-full pl-10 pr-4 py-2.5 border border-gray-300 rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-orange-500 focus:border-transparent"
            />
          </div>
          <div className="relative">
            <Filter
              className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400"
              size={16}
            />
            <select
              value={statusFilter}
              onChange={(e) => {
                setStatusFilter(e.target.value);
                setCurrentPage(1);
              }}
              className="pl-9 pr-8 py-2.5 border border-gray-300 rounded-xl text-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-orange-500 bg-white cursor-pointer w-full md:w-auto"
            >
              <option value="all">Tất cả trạng thái</option>
              <option value="PENDING">Chờ xác nhận</option>
              <option value="ACCEPTED">Đã xác nhận</option>
              <option value="DRIVER_ASSIGNED">Đang giao</option>
              <option value="DELIVERED">Đã giao</option>
              <option value="CANCELLED">Đã hủy</option>
            </select>
          </div>
        </div>
      </div>

      {/* Orders Table */}
      <div className="bg-white rounded-2xl shadow-sm border border-gray-200 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead className="bg-gray-50 border-b border-gray-200">
              <tr>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">
                  Mã đơn
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider hidden md:table-cell">
                  Chi nhánh
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider hidden md:table-cell">
                  Giao hàng
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider hidden md:table-cell">
                  Tài xế
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider hidden lg:table-cell">
                  Thanh toán
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">
                  Tổng tiền
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-left text-xs font-semibold text-gray-500 uppercase tracking-wider">
                  Trạng thái
                </th>
                <th className="px-4 lg:px-5 py-3.5 text-right text-xs font-semibold text-gray-500 uppercase tracking-wider">
                  Hành động
                </th>
              </tr>
            </thead>
            <tbody className="bg-white divide-y divide-gray-200">
              {loading ? (
                <tr>
                  <td colSpan={8} className="px-6 py-10 text-center text-gray-500">
                    Đang tải dữ liệu...
                  </td>
                </tr>
              ) : paginatedOrders.length === 0 ? (
                <tr>
                  <td colSpan={8} className="px-6 py-10 text-center text-gray-500">
                    {orders.length === 0
                      ? "Chưa có đơn hàng nào."
                      : "Không tìm thấy đơn hàng khớp bộ lọc."}
                  </td>
                </tr>
              ) : (
                paginatedOrders.map((order) => {
                  const id = order._id || order.id;
                  const shortId = id.toString().slice(-6).toUpperCase();
                  const unpaidOnline = isOnlineUnpaid(order);
                  return (
                    <tr key={id} className="hover:bg-gray-50 transition-colors">
                      <td className="px-4 lg:px-5 py-4 whitespace-nowrap">
                        <button
                          type="button"
                          onClick={() => handleViewDetail(order)}
                          className="text-sm font-bold text-gray-900 hover:text-orange-700 cursor-pointer text-left"
                          title={id}
                        >
                          #{shortId}
                        </button>
                        <div className="text-xs text-gray-500 mt-0.5">
                          {formatDate(order.createdAt)}
                        </div>
                        <div className="text-xs text-gray-500 md:hidden mt-1">
                          {order.deliveryPhone}
                        </div>
                      </td>
                      <td className="px-4 lg:px-5 py-4 hidden md:table-cell">
                        <div className="text-sm text-gray-900">
                          {order.branch?.name || "N/A"}
                        </div>
                      </td>
                      <td className="px-4 lg:px-5 py-4 hidden md:table-cell">
                        <div className="text-sm font-medium text-gray-900">
                          {order.deliveryPhone}
                        </div>
                        {order.deliveryAddress && (
                          <div className="text-xs text-gray-500 truncate max-w-[220px]">
                            {order.deliveryAddress}
                          </div>
                        )}
                      </td>
                      <td className="px-4 lg:px-5 py-4 hidden md:table-cell">
                        <div className="text-sm text-gray-900">
                          {order.driver?.name || (
                            <span className="text-gray-400 italic">Chưa có</span>
                          )}
                        </div>
                      </td>
                      <td className="px-4 lg:px-5 py-4 whitespace-nowrap hidden lg:table-cell">
                        <div className="text-sm text-gray-900">
                          {getPaymentMethodText(order.paymentMethod)}
                        </div>
                        <PaymentBadge order={order} />
                      </td>
                      <td className="px-4 lg:px-5 py-4 whitespace-nowrap">
                        <div className="text-sm font-bold text-gray-900">
                          {formatPrice(order.totalAmount)}
                        </div>
                      </td>
                      <td className="px-4 lg:px-5 py-4 whitespace-nowrap">
                        <span
                          className={`inline-flex items-center px-2.5 py-1 text-xs font-semibold rounded-full ${getStatusColor(
                            order.status
                          )}`}
                        >
                          {getStatusText(order.status)}
                        </span>
                      </td>
                      <td className="px-4 lg:px-5 py-4 whitespace-nowrap text-right text-sm font-medium">
                        <div className="inline-flex items-center gap-2 justify-end">
                          {/* Nút Xác nhận trực tiếp cho đơn PENDING */}
                          {order.status === "PENDING" && (
                            <button
                              type="button"
                              disabled={unpaidOnline || confirmingId === id}
                              onClick={() => handleQuickConfirm(order)}
                              title={
                                unpaidOnline
                                  ? "Đơn chuyển khoản chưa thanh toán nên chưa thể xác nhận"
                                  : "Xác nhận đơn và gửi cho tài xế"
                              }
                              className={`inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold transition-colors ${
                                unpaidOnline
                                  ? "bg-gray-100 text-gray-400 cursor-not-allowed border border-gray-200"
                                  : "bg-emerald-600 text-white hover:bg-emerald-700 cursor-pointer shadow-sm"
                              }`}
                            >
                              <CheckCircle2 size={14} />
                              <span>
                                {confirmingId === id ? "Đang xử lý..." : "Xác nhận"}
                              </span>
                            </button>
                          )}

                          {/* Nút Gán tài xế trực tiếp cho đơn ACCEPTED chưa có tài xế */}
                          {order.status === "ACCEPTED" && !order.driverId && (
                            <button
                              type="button"
                              onClick={() => handleAssignDriver(order)}
                              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-blue-600 text-white hover:bg-blue-700 transition-colors cursor-pointer shadow-sm"
                            >
                              <Truck size={14} />
                              <span>Gán tài xế</span>
                            </button>
                          )}

                          <DropdownMenu.Root>
                            <DropdownMenu.Trigger asChild>
                              <button
                                type="button"
                                aria-label="Thao tác khác"
                                className="p-2 rounded-lg hover:bg-gray-100 transition-colors cursor-pointer"
                              >
                                <MoreVertical size={18} className="text-gray-600" />
                              </button>
                            </DropdownMenu.Trigger>
                            <DropdownMenu.Portal>
                              <DropdownMenu.Content
                                className="min-w-[190px] bg-white rounded-xl shadow-lg border border-gray-200 p-1.5 z-50"
                                sideOffset={5}
                              >
                                <DropdownMenu.Item
                                  onClick={() => handleViewDetail(order)}
                                  className="flex items-center gap-2 px-3 py-2 text-sm text-gray-700 hover:bg-gray-100 rounded-lg cursor-pointer outline-none"
                                >
                                  <Eye size={16} />
                                  Xem chi tiết
                                </DropdownMenu.Item>
                                {order.status === "PENDING" && !unpaidOnline && (
                                  <DropdownMenu.Item
                                    onClick={() => handleQuickConfirm(order)}
                                    className="flex items-center gap-2 px-3 py-2 text-sm text-emerald-700 font-semibold hover:bg-emerald-50 rounded-lg cursor-pointer outline-none"
                                  >
                                    <CheckCircle2 size={16} />
                                    Xác nhận đơn
                                  </DropdownMenu.Item>
                                )}
                                <DropdownMenu.Item
                                  onClick={() => handleUpdateStatus(order)}
                                  className="flex items-center gap-2 px-3 py-2 text-sm text-gray-700 hover:bg-gray-100 rounded-lg cursor-pointer outline-none"
                                >
                                  <Package size={16} />
                                  Cập nhật trạng thái
                                </DropdownMenu.Item>
                                <DropdownMenu.Item
                                  onClick={() => handleAssignDriver(order)}
                                  className="flex items-center gap-2 px-3 py-2 text-sm text-gray-700 hover:bg-gray-100 rounded-lg cursor-pointer outline-none"
                                >
                                  <Truck size={16} />
                                  Gán tài xế
                                </DropdownMenu.Item>
                              </DropdownMenu.Content>
                            </DropdownMenu.Portal>
                          </DropdownMenu.Root>
                        </div>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>

        {totalPages > 1 && (
          <Pagination
            currentPage={validPage}
            totalPages={totalPages}
            onPageChange={setCurrentPage}
            itemsPerPage={itemsPerPage}
            totalItems={filteredOrders.length}
          />
        )}
      </div>

      {/* Order Detail Dialog */}
      <Dialog.Root open={detailDialogOpen} onOpenChange={setDetailDialogOpen}>
        <Dialog.Portal>
          <Dialog.Overlay className="fixed inset-0 bg-black/50 backdrop-blur-[2px] z-50" />
          <Dialog.Content className="fixed top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 bg-white rounded-2xl shadow-xl w-[94vw] max-w-2xl max-h-[90vh] overflow-y-auto z-50 p-6 border border-gray-200">
            <div className="flex items-center justify-between mb-5">
              <Dialog.Title className="text-xl font-bold text-gray-900">
                Chi tiết đơn hàng
              </Dialog.Title>
              <Dialog.Close asChild>
                <button className="p-2 rounded-lg hover:bg-gray-100 transition-colors cursor-pointer">
                  <X size={20} />
                </button>
              </Dialog.Close>
            </div>

            {selectedOrder && (
              <div className="space-y-4">
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <p className="text-xs text-gray-500 uppercase font-semibold">Mã đơn hàng</p>
                    <p className="font-semibold text-gray-900 break-all">
                      #{selectedOrder._id || selectedOrder.id}
                    </p>
                  </div>
                  <div>
                    <p className="text-xs text-gray-500 uppercase font-semibold">Ngày tạo</p>
                    <p className="font-semibold text-gray-900">
                      {formatDate(selectedOrder.createdAt)}
                    </p>
                  </div>
                  <div>
                    <p className="text-xs text-gray-500 uppercase font-semibold">Số điện thoại</p>
                    <p className="font-semibold text-gray-900">{selectedOrder.deliveryPhone}</p>
                  </div>
                  <div>
                    <p className="text-xs text-gray-500 uppercase font-semibold">Thanh toán</p>
                    <p className="font-semibold text-gray-900">
                      {getPaymentMethodText(selectedOrder.paymentMethod)}
                    </p>
                    <PaymentBadge order={selectedOrder} />
                  </div>
                  <div className="sm:col-span-2">
                    <p className="text-xs text-gray-500 uppercase font-semibold">Địa chỉ giao hàng</p>
                    <p className="font-semibold text-gray-900">{selectedOrder.deliveryAddress}</p>
                  </div>
                  <div className="sm:col-span-2">
                    <p className="text-xs text-gray-500 uppercase font-semibold mb-2">Món trong đơn</p>
                    <div className="bg-gray-50 rounded-xl p-4 space-y-3 border border-gray-200">
                      {selectedOrder.orderItem?.map((item, index) => (
                        <div key={index} className="flex justify-between items-center gap-3">
                          <div>
                            <p className="font-medium text-gray-900">
                              {item.product?.name || item.combo?.name || "Sản phẩm không xác định"}
                            </p>
                            <p className="text-xs text-gray-500">
                              {item.combo ? "Combo" : "Sản phẩm"} × {item.quantity}
                            </p>
                          </div>
                          <p className="font-semibold text-gray-900">
                            {formatPrice(item.price * item.quantity)}
                          </p>
                        </div>
                      ))}
                    </div>
                  </div>
                  <div className="sm:col-span-2 border-t border-gray-200 pt-4 flex justify-between items-center">
                    <span className="text-sm font-semibold text-gray-600">Tổng tiền</span>
                    <span className="font-extrabold text-orange-700 text-xl">
                      {formatPrice(selectedOrder.totalAmount)}
                    </span>
                  </div>
                  <div className="sm:col-span-2 flex items-center justify-between pt-2">
                    <span
                      className={`inline-block px-3 py-1 text-sm font-semibold rounded-full ${getStatusColor(
                        selectedOrder.status
                      )}`}
                    >
                      {getStatusText(selectedOrder.status)}
                    </span>
                    {selectedOrder.status === "PENDING" && !isOnlineUnpaid(selectedOrder) && (
                      <button
                        type="button"
                        onClick={async () => {
                          await handleQuickConfirm(selectedOrder);
                          setDetailDialogOpen(false);
                        }}
                        className="inline-flex items-center gap-2 px-4 py-2 bg-emerald-600 text-white rounded-xl font-bold text-sm hover:bg-emerald-700 cursor-pointer"
                      >
                        <CheckCircle2 size={16} />
                        Xác nhận đơn ngay
                      </button>
                    )}
                  </div>
                </div>
              </div>
            )}
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>

      {/* Update Status Dialog */}
      <Dialog.Root open={statusDialogOpen} onOpenChange={setStatusDialogOpen}>
        <Dialog.Portal>
          <Dialog.Overlay className="fixed inset-0 bg-black/50 backdrop-blur-[2px] z-50" />
          <Dialog.Content className="fixed top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 bg-white rounded-2xl shadow-xl w-[94vw] max-w-md z-50 p-6 border border-gray-200">
            <div className="flex items-center justify-between mb-5">
              <Dialog.Title className="text-xl font-bold text-gray-900">
                Cập nhật trạng thái
              </Dialog.Title>
              <Dialog.Close asChild>
                <button className="p-2 rounded-lg hover:bg-gray-100 transition-colors cursor-pointer">
                  <X size={20} />
                </button>
              </Dialog.Close>
            </div>

            {selectedOrder && (
              <div className="space-y-4">
                <p className="text-sm text-gray-600">
                  Đơn hàng: <strong className="break-all">#{selectedOrder._id || selectedOrder.id}</strong>
                </p>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Trạng thái mới
                  </label>
                  <select
                    id="status-select"
                    className="w-full px-4 py-2.5 border border-gray-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-orange-500"
                    defaultValue={selectedOrder.status}
                  >
                    {[
                      ["PENDING", "Chờ xác nhận"],
                      ["ACCEPTED", "Đã xác nhận"],
                      ["DRIVER_ASSIGNED", "Đang giao"],
                      ["DELIVERED", "Đã giao"],
                      ["CANCELLED", "Đã hủy"],
                    ]
                      .filter(
                        ([value]) =>
                          value === selectedOrder.status ||
                          (NEXT_STATUSES[selectedOrder.status] || []).includes(value)
                      )
                      .map(([value, label]) => (
                        <option key={value} value={value}>
                          {label}
                        </option>
                      ))}
                  </select>
                </div>
                <div className="flex gap-3 pt-2">
                  <Dialog.Close asChild>
                    <button className="flex-1 px-4 py-2.5 border border-gray-300 rounded-xl hover:bg-gray-50 transition-colors cursor-pointer font-medium">
                      Hủy
                    </button>
                  </Dialog.Close>
                  <button
                    onClick={() => {
                      const select = document.getElementById("status-select");
                      confirmStatusUpdate(select.value);
                    }}
                    className="flex-1 px-4 py-2.5 bg-orange-700 text-white rounded-xl hover:bg-orange-800 transition-colors cursor-pointer font-bold"
                  >
                    Cập nhật
                  </button>
                </div>
              </div>
            )}
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>

      {/* Assign Driver Dialog */}
      <Dialog.Root open={assignDialogOpen} onOpenChange={setAssignDialogOpen}>
        <Dialog.Portal>
          <Dialog.Overlay className="fixed inset-0 bg-black/50 backdrop-blur-[2px] z-50" />
          <Dialog.Content className="fixed top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 bg-white rounded-2xl shadow-xl w-[94vw] max-w-md z-50 p-6 border border-gray-200">
            <div className="flex items-center justify-between mb-5">
              <Dialog.Title className="text-xl font-bold text-gray-900">
                Gán tài xế
              </Dialog.Title>
              <Dialog.Close asChild>
                <button className="p-2 rounded-lg hover:bg-gray-100 transition-colors cursor-pointer">
                  <X size={20} />
                </button>
              </Dialog.Close>
            </div>

            {selectedOrder && (
              <div className="space-y-4">
                <p className="text-sm text-gray-600">
                  Đơn hàng: <strong className="break-all">#{selectedOrder._id || selectedOrder.id}</strong>
                </p>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Chọn tài xế
                  </label>
                  <select
                    id="driver-select"
                    className="w-full px-4 py-2.5 border border-gray-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-orange-500"
                    defaultValue=""
                  >
                    <option value="" disabled>
                      -- Chọn tài xế --
                    </option>
                    {drivers.map((driver) => (
                      <option key={driver.id} value={driver.id}>
                        {driver.name} - {driver.status}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="flex gap-3 pt-2">
                  <Dialog.Close asChild>
                    <button className="flex-1 px-4 py-2.5 border border-gray-300 rounded-xl hover:bg-gray-50 transition-colors cursor-pointer font-medium">
                      Hủy
                    </button>
                  </Dialog.Close>
                  <button
                    onClick={() => {
                      const select = document.getElementById("driver-select");
                      if (select.value) confirmAssign(select.value);
                    }}
                    className="flex-1 px-4 py-2.5 bg-blue-600 text-white rounded-xl hover:bg-blue-700 transition-colors cursor-pointer font-bold"
                  >
                    Xác nhận
                  </button>
                </div>
              </div>
            )}
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>
    </div>
  );
}
