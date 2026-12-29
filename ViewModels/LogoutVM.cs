using RestaurantOrderingApp.Dialog_Service;
using RestaurantOrderingApp.Utils;

namespace RestaurantOrderingApp.ViewModels
{
    public class LogoutVM : BaseViewModel
    {
        private readonly IDialogService _dialogService;
        private readonly CartService _cartService;

        public string InfoMessage { get; set; }
        public RelayCommand YesCommand { get; set; }
        public RelayCommand NoCommand { get; set; }

        public LogoutVM(IDialogService dialogService, CartService cartService)
        {
            _dialogService = dialogService;
            _cartService = cartService;

            InitializeCommands();
        }
        private void InitializeCommands()
        {
            YesCommand = new(_ =>
            {
                _cartService.Items.Clear();
                _dialogService.ShowWelcomeView();
                _dialogService.ShowLoginWindow();
                _dialogService.CloseRestaurantWindow();
                _dialogService.CloseLogoutWindow();
            });
            NoCommand = new(_ => _dialogService.CloseLogoutWindow());
        }
    }
}
