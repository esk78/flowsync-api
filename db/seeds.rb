# frozen_string_literal: true

# System categories — shared templates copied to every new user on sign-up.
# user_id is nil intentionally: these rows belong to the system, not a user.

SYSTEM_CATEGORIES = [
  # Income
  { name: 'Salary',         icon: '💼', color: '#1D9E75', kind: :income,   is_system: true },
  { name: 'Freelance',      icon: '💻', color: '#2FA67A', kind: :income,   is_system: true },
  { name: 'Investment',     icon: '📈', color: '#378ADD', kind: :income,   is_system: true },
  { name: 'Other income',   icon: '💰', color: '#7F77DD', kind: :income,   is_system: true },

  # Expense
  { name: 'Rent',           icon: '🏠', color: '#D85A30', kind: :expense,  is_system: true },
  { name: 'Utilities',      icon: '💡', color: '#EF9F27', kind: :expense,  is_system: true },
  { name: 'Groceries',      icon: '🛒', color: '#E24B4A', kind: :expense,  is_system: true },
  { name: 'Transport',      icon: '🚗', color: '#6B6B6B', kind: :expense,  is_system: true },
  { name: 'Marketing',      icon: '📣', color: '#7F77DD', kind: :expense,  is_system: true },
  { name: 'Taxes',          icon: '🏛️',  color: '#BA7517', kind: :expense,  is_system: true },
  { name: 'Salary expense', icon: '👥', color: '#3C3489', kind: :expense,  is_system: true },
  { name: 'Software',       icon: '🖥️',  color: '#378ADD', kind: :expense,  is_system: true },
  { name: 'Other expense',  icon: '📦', color: '#9C9A92', kind: :expense,  is_system: true },

  # Transfer
  { name: 'Transfer',       icon: '🔄', color: '#73726C', kind: :transfer, is_system: true }
].freeze

SYSTEM_CATEGORIES.each do |attrs|
  Category.find_or_create_by!(
    name:      attrs[:name],
    is_system: true,
    user_id:   nil
  ) do |cat|
    cat.assign_attributes(attrs)
  end
end

puts "Seeded #{Category.system.count} system categories"
