require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  setup do
    @loan = Loan.new(due_on: Date.current - 2)
  end

  test "due_label: prestito scaduto, singolare e plurale" do
    # Prestito scaduto 2 giorni fa => atteso: "2 giorni di ritardo"
    assert_equal "2 giorni di ritardo", due_label(@loan)

    # Prestito scaduto da 1 gionro => atteso: "1 giorno di ritardo"
    @loan.due_on = Date.current - 1
    assert_equal "1 giorno di ritardo", due_label(@loan)
  end

  test "due_label: prestito in scadenza oggi" do
    # Prestito scaduto oggi => atteso: "Scade oggi"
    @loan.due_on = Date.current
    assert_equal "Scade oggi", due_label(@loan)
  end

  test "due_label: prestito in scadenza, singolare e plurale" do
    # Prestito in scadenza tra 1 giorni => atteso: "Tra 1 giorno"
    @loan.due_on = Date.current + 1
    assert_equal "Tra 1 giorno", due_label(@loan)

    # Prestito in scadenza tra 2 giorni => atteso: "Tra 2 giorni"
    @loan.due_on =  Date.current + 2
    assert_equal "Tra 2 giorni", due_label(@loan)
  end
end
